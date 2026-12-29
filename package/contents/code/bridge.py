"""Keep one Codex stdio connection alive for a Plasma widget instance."""

import asyncio
from collections import deque
import fcntl
import json
import os
from pathlib import Path
import re
import shutil
import socket
import subprocess
import sys
import time
from urllib.parse import unquote

IDLE_SECONDS = 90
MAX_LINE = 8 * 1024 * 1024


def codex_path():
    bundled = Path("/usr/lib/chatgpt/resources/codex")
    if executable := shutil.which("codex"):
        return executable
    if bundled.is_file() and os.access(bundled, os.X_OK):
        return str(bundled)
    raise ValueError("Codex CLI was not found. Install it and run codex login.")


def runtime_path(instance):
    if not re.fullmatch(r"[a-z0-9]{12,32}", instance):
        raise ValueError("Invalid widget instance.")
    directory = Path(os.environ.get("XDG_RUNTIME_DIR", f"/run/user/{os.getuid()}")) / "codex-plasma"
    directory.mkdir(mode=0o700, exist_ok=True)
    if directory.is_symlink() or directory.stat().st_uid != os.getuid() or directory.stat().st_mode & 0o077:
        raise ValueError("Codex Chat requires a private runtime directory.")
    return directory / f"{instance}.sock"


def encode(payload):
    return json.dumps(payload, ensure_ascii=True).encode("utf-8") + b"\n"


async def serve(path):
    active_at = time.monotonic()
    inbox = deque()
    closed = asyncio.Event()
    process = await asyncio.create_subprocess_exec(
        codex_path(), "app-server", "--listen", "stdio://",
        cwd=Path.home(), stdin=asyncio.subprocess.PIPE, stdout=asyncio.subprocess.PIPE,
        stderr=subprocess.DEVNULL, limit=MAX_LINE,
    )

    async def read_codex():
        try:
            while line := await process.stdout.readline():
                event = json.loads(line)
                method = event.get("method", "")
                if method not in {"item/reasoning/textDelta", "rawResponseItem/completed"}:
                    inbox.append(event)
                if len(inbox) > 20000:
                    raise RuntimeError("The widget stopped reading Codex events.")
        except (ValueError, RuntimeError):
            inbox.append({"method": "bridge/error", "params": {"message": "Codex returned too many events or invalid output."}})
        finally:
            closed.set()

    async def exchange(reader, writer):
        nonlocal active_at
        try:
            packet = json.loads(await asyncio.wait_for(reader.readline(), timeout=5))
            active_at = time.monotonic()
            for message in packet.get("messages", []):
                process.stdin.write(encode(message))
            if packet.get("messages"):
                await process.stdin.drain()
            events = [inbox.popleft() for _ in range(min(200, len(inbox)))]
            writer.write(encode({"events": events, "closed": closed.is_set()}))
            await writer.drain()
        except (OSError, ValueError, asyncio.TimeoutError):
            return
        finally:
            writer.close()

    server = await asyncio.start_unix_server(exchange, str(path), limit=MAX_LINE)
    read_task = asyncio.create_task(read_codex())
    try:
        async with server:
            while time.monotonic() - active_at < IDLE_SECONDS:
                if closed.is_set() and not inbox:
                    break
                await asyncio.sleep(0.5)
    finally:
        path.unlink(missing_ok=True)
        read_task.cancel()
        if process.returncode is None:
            process.terminate()
            try:
                await asyncio.wait_for(process.wait(), timeout=3)
            except asyncio.TimeoutError:
                process.kill()
                await process.wait()


def transact(path, packet):
    with socket.socket(socket.AF_UNIX) as connection:
        connection.settimeout(5)
        connection.connect(str(path))
        connection.sendall(encode(packet))
        with connection.makefile("rb") as stream:
            return json.loads(stream.readline(MAX_LINE))


def exchange(path, packet):
    try:
        return transact(path, packet)
    except (FileNotFoundError, ConnectionRefusedError):
        if not packet.get("start"):
            return {"closed": True, "events": []}

    # A simultaneous first request must not start another server on the same socket.
    with (path.parent / "launch.lock").open("a") as lock:
        fcntl.flock(lock, fcntl.LOCK_EX)
        try:
            return transact(path, packet)
        except (FileNotFoundError, ConnectionRefusedError):
            codex_path()
            path.unlink(missing_ok=True)
            subprocess.Popen(
                [sys.executable, str(Path(__file__).resolve()), "--serve", path.stem],
                stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL,
                start_new_session=True,
            )
        for _ in range(60):
            try:
                return transact(path, packet)
            except (FileNotFoundError, ConnectionRefusedError):
                time.sleep(0.05)
    raise ValueError("The local Codex server did not start.")


def main():
    if len(sys.argv) == 3 and sys.argv[1] == "--serve":
        asyncio.run(serve(runtime_path(sys.argv[2])))
        return
    try:
        request = json.loads(unquote(sys.argv[1]))
        print(json.dumps(exchange(runtime_path(request["instance"]), request)))
    except (OSError, ValueError, KeyError, IndexError) as error:
        print(json.dumps({"error": str(error)}))


if __name__ == "__main__":
    main()
