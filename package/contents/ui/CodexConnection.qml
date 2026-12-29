import QtQuick
import org.kde.plasma.plasma5support as Plasma5Support

Item {
    id: connection
    visible: false

    signal notification(string method, var params)
    signal serverRequest(var request)
    signal failed(string message)

    property string instance: instanceId()

    function instanceId() {
        return Date.now().toString(36) + Math.random().toString(36).slice(2, 12)
    }
    property int sequence: 0
    property var pending: ({})
    property var outbox: []
    property var waiting: []
    property string command: ""
    property bool open: false
    property bool ready: false
    property bool active: false
    property int polls: 0

    function call(method, params, complete, reject) {
        function enqueue() {
            const id = ++connection.sequence
            connection.pending[id] = {complete: complete, reject: reject}
            connection.outbox.push({method: method, params: params, id: id})
        }
        if (ready) {
            enqueue()
        } else {
            waiting.push(enqueue)
            if (!open) {
                open = true
                const id = ++sequence
                pending[id] = {
                    complete: () => {
                        ready = true
                        outbox.push({method: "initialized"})
                        const requests = waiting
                        waiting = []
                        requests.forEach(start => start())
                    },
                    reject: message => disconnect(message)
                }
                outbox.push({
                    method: "initialize", id: id,
                    params: {
                        clientInfo: {name: "codex_plasma_chat", title: "Codex Chat for Plasma", version: "0.2.2"},
                        capabilities: {optOutNotificationMethods: ["item/reasoning/textDelta", "rawResponseItem/completed"]}
                    }
                })
            }
        }
        exchange()
    }

    function respond(id, result, error) {
        outbox.push(error ? {id: id, error: error} : {id: id, result: result})
        exchange()
    }

    function disconnect(message) {
        pending = ({})
        waiting = []
        outbox = []
        polls = 0
        instance = instanceId()
        open = false
        ready = false
        connection.failed(message)
    }

    function exchange() {
        if (!open || command)
            return
        const url = String(Qt.resolvedUrl("../code/bridge.py"))
        if (!runner.valid || !url.startsWith("file:///")) {
            disconnect(i18n("The Plasma executable engine is unavailable."))
            return
        }
        const helper = decodeURIComponent(url.slice(7)).replace(/'/g, "'\\''")
        const packet = encodeURIComponent(JSON.stringify({
            instance: instance, messages: outbox, start: !ready && polls === 0, serial: ++polls
        })).replace(/'/g, "%27")
        outbox = []
        command = "/usr/bin/python3 '" + helper + "' '" + packet + "'"
        runner.connectSource(command)
    }

    Timer {
        interval: connection.active || Object.keys(connection.pending).length > 0 ? 350 : 12000
        running: connection.open
        repeat: true
        onTriggered: connection.exchange()
    }

    Plasma5Support.DataSource {
        id: runner
        engine: "executable"
        onNewData: (source, data) => {
            if (source !== connection.command)
                return
            disconnectSource(source)
            connection.command = ""
            let packet
            try {
                packet = JSON.parse(data["stdout"])
            } catch (error) {
                const exitCode = Number(data["exit code"] ?? data["exitCode"] ?? 0)
                const stderr = String(data["stderr"] || "")
                if (stderr.includes("can't open file"))
                    connection.disconnect(i18n("The Codex helper file is missing. Reload Plasma after upgrading the widget."))
                else if (exitCode !== 0)
                    connection.disconnect(i18n("The Codex helper exited with code %1.", exitCode))
                else
                    connection.disconnect(i18n("The Codex helper did not return a valid response."))
                return
            }
            if (packet.error || packet.closed) {
                connection.disconnect(packet.error || i18n("The local Codex connection closed."))
                return
            }
            for (const event of packet.events) {
                if (event.method && event.id !== undefined) {
                    connection.serverRequest(event)
                } else if (event.method) {
                    connection.notification(event.method, event.params || {})
                } else {
                    const callback = connection.pending[event.id]
                    if (!callback)
                        continue
                    delete connection.pending[event.id]
                    if (event.error)
                        callback.reject(event.error.message)
                    else
                        callback.complete(event.result)
                }
            }
            if (connection.outbox.length > 0)
                connection.exchange()
        }
    }
}
