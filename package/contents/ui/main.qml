import QtQuick
import QtCore
import QtQuick.Window
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasmoid

PlasmoidItem {
    id: root

    readonly property bool verticalPanel: Plasmoid.formFactor === PlasmaCore.Types.Vertical
    readonly property bool inPanel: verticalPanel || Plasmoid.formFactor === PlasmaCore.Types.Horizontal
    property string panelDraft: ""

    preferredRepresentation: inPanel ? compactRepresentation : fullRepresentation

    function openPanelChat() {
        if (!root.inPanel || !root.compactRepresentationItem)
            return
        panelPopup.show()
        panelPopup.requestActivate()
        panelChat.focusComposer()
    }

    onExpandedChanged: () => {
        if (root.inPanel && root.expanded) {
            root.expanded = false
            root.openPanelChat()
        }
    }

    PlasmaCore.Dialog {
        id: panelPopup

        visualParent: root.compactRepresentationItem
        location: Plasmoid.location
        type: PlasmaCore.Dialog.AppletPopup
        flags: Qt.WindowStaysOnTopHint
        hideOnWindowDeactivate: true
        backgroundHints: panelChat.hasPanelContent ? PlasmaCore.Dialog.StandardBackground
                                                   : PlasmaCore.Dialog.NoBackground

        Item {
            id: panelSurface

            property Item activeCorner: null
            readonly property int maxWidth: Math.max(300, Screen.width - 48)
            readonly property int maxHeight: Math.max(200, Screen.height - 88)

            function boundedWidth(value) {
                return Math.min(maxWidth, Math.max(300, value))
            }

            function boundedHeight(value) {
                return Math.min(maxHeight, Math.max(200, value))
            }

            width: boundedWidth(panelChat.hasPanelContent ? (activeCorner ? activeCorner.previewWidth
                                                                          : Plasmoid.configuration.panelChatWidth)
                                                          : 440)
            height: panelChat.hasPanelContent ? boundedHeight(activeCorner ? activeCorner.previewHeight
                                                                          : Plasmoid.configuration.panelChatHeight)
                                              : panelChat.composerHeight

            ChatView {
                id: panelChat

                anchors.fill: parent
                anchors.margins: hasPanelContent ? 6 : 0
                controller: root
                panelMode: true
                settings: Plasmoid.configuration
                messages: transcript
                activity: activityLog
                savedThreads: savedChats

                Shortcut {
                    sequence: "Escape"
                    onActivated: panelPopup.hide()
                }
            }

            Item {
                id: resizeOverlay

                parent: panelPopup.contentItem
                anchors.fill: parent
                visible: panelChat.hasPanelContent
                z: 1

                Repeater {
                    id: corners
                    model: 4

                    PanelResizeHandle {
                        id: corner

                        required property int index
                        fromLeft: index % 2 === 0
                        fromTop: index < 2
                        sizeSource: panelSurface

                        onResizeStarted: panelSurface.activeCorner = corner
                        onResizeCanceled: panelSurface.activeCorner = null
                        onResizeCommitted: (width, height) => {
                            Plasmoid.configuration.panelChatWidth = panelSurface.boundedWidth(width)
                            Plasmoid.configuration.panelChatHeight = panelSurface.boundedHeight(height)
                            panelSurface.activeCorner = null
                        }
                    }
                }
            }
        }
    }

    property string threadId: ""
    property string turnId: ""
    property string status: ""
    property bool working: false
    property bool loadingHistory: false
    property var approvalQueue: []
    readonly property var approval: approvalQueue.length ? approvalQueue[0] : null
    property var liveRows: ({})
    property string historyCursor: ""
    property string olderCursor: ""
    property bool historyVisible: false
    property bool activityVisible: true
    property bool ephemeral: false
    property bool needsResume: false
    property var activeItems: ({})
    readonly property bool disposable: threadId ? ephemeral : Plasmoid.configuration.temporary

    ListModel { id: transcript }
    ListModel { id: activityLog }
    ListModel { id: savedChats }

    function settings() {
        const config = Plasmoid.configuration
        const params = {
            sandbox: config.allowWrites ? "workspace-write" : "read-only",
            approvalPolicy: config.askApproval ? "on-request" : "never",
            approvalsReviewer: "user"
        }
        if (config.defaultModel.trim())
            params.model = config.defaultModel.trim()
        const folder = config.workspace.trim()
        if (folder) {
            const home = StandardPaths.writableLocation(StandardPaths.HomeLocation)
            params.cwd = folder.startsWith("~/") ? home + folder.slice(1) : folder
        }
        return params
    }

    function fail(message) {
        status = message
        working = false
        loadingHistory = false
        turnId = ""
        approvalQueue = []
    }

    function addEntry(speaker, message) {
        if (message)
            transcript.append({speaker: speaker, message: message})
    }

    function resetDisplay() {
        transcript.clear()
        activityLog.clear()
        liveRows = ({})
        olderCursor = ""
        status = ""
    }

    function newChat() {
        if (working || loadingHistory)
            return
        if (threadId && !needsResume) {
            backend.call("thread/unsubscribe", {threadId: threadId}, () => {}, () => {})
        }
        threadId = ""
        needsResume = false
        historyVisible = false
        resetDisplay()
    }

    function send(text) {
        const prompt = text.trim()
        if (!prompt || working || loadingHistory)
            return false
        working = true
        historyVisible = false
        status = ""
        liveRows = ({})
        activeItems = ({})
        activityLog.clear()

        function startTurn() {
            addEntry(i18n("You"), prompt)
            backend.call("turn/start", {
                threadId: threadId, input: [{type: "text", text: prompt, text_elements: []}]
            }, result => {
                if (working && result.turn.status === "inProgress")
                    turnId = result.turn.id
            }, fail)
        }
        if (threadId && needsResume) {
            const options = settings()
            delete options.cwd
            options.threadId = threadId
            options.excludeTurns = true
            backend.call("thread/resume", options, () => {
                needsResume = false
                startTurn()
            }, fail)
        } else if (threadId) {
            startTurn()
        } else {
            const params = settings()
            params.ephemeral = Plasmoid.configuration.temporary
            backend.call("thread/start", params, result => {
                threadId = result.thread.id
                ephemeral = result.thread.ephemeral
                startTurn()
            }, fail)
        }
        return true
    }

    function stop() {
        if (threadId && turnId)
            backend.call("turn/interrupt", {threadId: threadId, turnId: turnId}, () => {}, message => {
                root.status = message
            })
    }

    function listHistory(firstPage) {
        if (working || loadingHistory || Plasmoid.configuration.temporary)
            return
        if (firstPage) {
            savedChats.clear()
            historyCursor = ""
            historyVisible = true
        }
        status = ""
        loadingHistory = true
        const params = {
            limit: 25, sortKey: "updated_at",
            sourceKinds: ["cli", "vscode", "exec", "appServer"], currentAccountOnly: true
        }
        if (historyCursor)
            params.cursor = historyCursor
        backend.call("thread/list", params, result => {
            for (const thread of result.data) {
                if (!thread.ephemeral)
                    savedChats.append({chatId: thread.id, title: thread.name || thread.preview || i18n("Untitled chat"), folder: thread.cwd || ""})
            }
            historyCursor = result.nextCursor || ""
            loadingHistory = false
        }, fail)
    }

    function loadTurns(cursor) {
        loadingHistory = true
        const params = {threadId: threadId, limit: 30, sortDirection: "desc", itemsView: "full"}
        if (cursor)
            params.cursor = cursor
        backend.call("thread/turns/list", params, result => {
            const entries = []
            for (const turn of result.data.slice().reverse()) {
                for (const item of turn.items || []) {
                    if (item.type === "userMessage") {
                        const text = item.content.filter(part => part.type === "text").map(part => part.text).join("\n")
                        if (text)
                            entries.push({speaker: i18n("You"), message: text})
                    } else if (item.type === "agentMessage" && item.text) {
                        entries.push({speaker: i18n("Codex"), message: item.text})
                    }
                }
            }
            for (let index = entries.length - 1; index >= 0; --index)
                transcript.insert(0, entries[index])
            olderCursor = result.nextCursor || ""
            loadingHistory = false
        }, fail)
    }

    function openThread(id) {
        if (loadingHistory || working)
            return
        loadingHistory = true
        backend.call("thread/read", {threadId: id, includeTurns: false}, result => {
            const alreadyAttached = threadId === id && !needsResume
            if (threadId && threadId !== id && !needsResume)
                backend.call("thread/unsubscribe", {threadId: threadId}, () => {}, () => {})
            resetDisplay()
            threadId = result.thread.id
            ephemeral = result.thread.ephemeral
            needsResume = !alreadyAttached
            historyVisible = false
            loadTurns("")
        }, fail)
    }

    function logActivity(text) {
        if (text) {
            activityLog.append({message: text.slice(0, 1200)})
            if (activityLog.count > 80)
                activityLog.remove(0)
        }
    }

    function updateReply(id, delta, complete) {
        if (!delta && complete)
            return
        const row = liveRows[id]
        if (row === undefined) {
            liveRows[id] = transcript.count
            transcript.append({speaker: i18n("Codex"), message: delta})
        } else {
            transcript.setProperty(row, "message", complete ? delta : transcript.get(row).message + delta)
        }
    }

    function itemActivity(item) {
        switch (item.type) {
        case "commandExecution":
            return item.command || i18n("Running command")
        case "fileChange":
            return i18n("Changing %1", item.changes.map(change => change.path).join(", "))
        case "mcpToolCall":
            return i18n("Using %1/%2", item.server, item.tool)
        case "dynamicToolCall":
            return i18n("Using %1", item.tool)
        case "webSearch":
            return i18n("Searching the web for %1", item.query)
        case "reasoning":
            return i18n("Thinking")
        case "plan":
            return i18n("Updating plan")
        default:
            return ""
        }
    }

    function approvalDetails(request) {
        if (!request)
            return ""
        const params = request.params
        return [request.action, params.cwd, params.reason].filter(value => value).join("\n")
    }

    function answerApproval(accept) {
        if (!approval)
            return
        const request = approval
        approvalQueue = approvalQueue.slice(1)
        backend.respond(request.id, {decision: accept ? "accept" : "decline"})
    }

    CodexConnection {
        id: backend
        active: root.working || root.loadingHistory || root.approval !== null

        onFailed: message => {
            root.threadId = ""
            root.needsResume = false
            root.approvalQueue = []
            root.fail(message)
        }

        onServerRequest: request => {
            const params = request.params || {}
            switch (request.method) {
            case "item/commandExecution/requestApproval":
            case "item/fileChange/requestApproval":
                if (params.threadId === root.threadId && root.working) {
                    const item = root.activeItems[params.itemId]
                    request.action = params.command || (item ? root.itemActivity(item) : "")
                    root.approvalQueue = root.approvalQueue.concat([request])
                } else {
                    backend.respond(request.id, {decision: "decline"})
                }
                break
            case "item/permissions/requestApproval":
                backend.respond(request.id, {permissions: {}, scope: "turn"})
                root.logActivity(i18n("Additional sandbox permissions declined."))
                break
            default:
                backend.respond(request.id, null, {code: -32601, message: "This request is unsupported by the widget."})
                root.logActivity(i18n("Unsupported request: %1", request.method))
            }
        }

        onNotification: (method, params) => {
            if (method === "bridge/error") {
                root.fail(params.message)
                return
            }
            if (!root.threadId || params.threadId !== root.threadId)
                return
            switch (method) {
            case "turn/started":
                root.turnId = params.turn.id
                root.working = true
                break
            case "item/agentMessage/delta":
                root.updateReply(params.itemId, params.delta, false)
                break
            case "item/started":
                root.activeItems[params.item.id] = params.item
                root.logActivity(root.itemActivity(params.item))
                break
            case "item/completed":
                delete root.activeItems[params.item.id]
                if (params.item.type === "agentMessage")
                    root.updateReply(params.item.id, params.item.text, true)
                else if (params.item.type === "reasoning" && params.item.summary)
                    root.logActivity(params.item.summary.join("\n"))
                else if (params.item.type === "commandExecution" && params.item.status !== "completed")
                    root.logActivity(i18n("Command %1", params.item.status))
                break
            case "item/commandExecution/outputDelta":
                root.logActivity(params.delta)
                break
            case "serverRequest/resolved":
                root.approvalQueue = root.approvalQueue.filter(request => request.id !== params.requestId)
                break
            case "error":
                if (!params.willRetry)
                    root.status = params.error.message
                break
            case "turn/completed":
                root.working = false
                root.turnId = ""
                root.approvalQueue = []
                if (params.turn.error)
                    root.status = params.turn.error.message
                else if (params.turn.status === "interrupted")
                    root.status = i18n("Stopped.")
                break
            }
        }
    }

    compactRepresentation: PanelComposer {
        controller: root
        vertical: root.verticalPanel
    }

    fullRepresentation: ChatView {
        controller: root
        settings: Plasmoid.configuration
        messages: transcript
        activity: activityLog
        savedThreads: savedChats
    }
}
