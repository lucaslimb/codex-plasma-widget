# Codex Chat for KDE Plasma

A Plasma 6 desktop widget for the Codex CLI. Send prompts without opening the ChatGPT app, stream replies, follow agent activity, and resume local Codex chats.

## Install

**Requirements** — Plasma 6 with Plasma5Support and its executable engine, Python 3.8+, and the Codex CLI with App Server support. Make sure `codex` is on your desktop session's PATH and run `codex login` if needed. The widget uses your existing CLI sign-in.

From the repository root:

```sh
kpackagetool6 --type Plasma/Applet --install ./package
```

Open **Add Widgets** in desktop Edit Mode and add **Codex Chat**. Press **Enter** to send a message. To preview the widget in a window, run `plasmawindowed local.codex.chat`.

## Configure

Right-click the widget and choose **Configure Codex Chat**.

- **Session** — Choose a project folder and model, enable workspace edits or approval prompts, and select saved or disposable chats. By default, Codex starts in your home directory with read-only access, approval prompts disabled, and chats saved to local CLI history. Disposable chats keep context during the session without saving a local transcript.
- **Appearance** — Enable a minimalist layout or toggle the title, icons, and activity display.

**Clear display** keeps the current chat context. **New chat** starts a fresh conversation.

## Upgrade or uninstall

Upgrade with `kpackagetool6 --type Plasma/Applet --upgrade ./package`, then log out and back in to reload the widget.

To uninstall, remove the widget from your desktop, then run `kpackagetool6 --type Plasma/Applet --remove local.codex.chat`.
