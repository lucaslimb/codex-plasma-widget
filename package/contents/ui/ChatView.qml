import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

ColumnLayout {
    id: view

    required property var controller
    required property var settings
    required property var messages
    required property var activity
    required property var savedThreads
    property bool panelMode: false

    function focusComposer() {
        composer.forceActiveFocus(Qt.PopupFocusReason)
    }

    readonly property bool hasMessages: messages.count > 0
    readonly property bool history: controller.historyVisible
    readonly property bool busy: controller.working || controller.loadingHistory
    readonly property bool hasPanelContent: hasMessages || history || busy || controller.status.length > 0
    readonly property bool showContent: panelMode ? hasPanelContent
                                                   : (hasMessages || history || controller.working)
    readonly property int composerHeight: composerRow.implicitHeight + 2 * Kirigami.Units.smallSpacing
    readonly property bool showHeader: settings.showTitle && (!panelMode || hasPanelContent)
    Layout.minimumWidth: 245
    Layout.minimumHeight: 52
    Layout.preferredWidth: 440
    Layout.preferredHeight: 76
    spacing: Kirigami.Units.smallSpacing

    RowLayout {
        visible: view.showHeader
        Layout.fillWidth: true
        Layout.topMargin: Kirigami.Units.smallSpacing
        Layout.leftMargin: Kirigami.Units.smallSpacing
        Layout.rightMargin: Kirigami.Units.smallSpacing

        Controls.Label {
            visible: view.history || view.settings.showTitle
            text: view.history ? i18n("Saved chats") : i18n("Codex")
            font.bold: true
        }

        Item { Layout.fillWidth: true }

        Controls.Label {
            visible: !view.history
            text: view.controller.disposable ? i18n("Disposable") : i18n("Saved")
            opacity: 0.65
        }

        Loader {
            sourceComponent: actions
            active: visible
            visible: parent.visible
        }
    }

    Component {
        id: actions
        RowLayout {
            spacing: 0
            IconButton {
                visible: view.settings.showHistory && !view.settings.temporary
                icon.name: "document-open"
                text: view.history ? i18n("Close saved chats") : i18n("Open saved chats")
                enabled: !view.busy
                onClicked: {
                    if (view.history)
                        view.controller.historyVisible = false
                    else
                        view.controller.listHistory(true)
                }
            }
            IconButton {
                visible: view.settings.showNew
                icon.name: "document-new"
                text: i18n("New chat")
                enabled: !view.busy && (view.controller.threadId.length > 0 || view.history || view.hasMessages)
                onClicked: {
                    view.controller.newChat()
                    composer.forceActiveFocus()
                }
            }
            IconButton {
                visible: view.settings.showClear
                icon.name: "edit-clear-all"
                text: i18n("Clear display and keep the current chat")
                enabled: !view.busy && view.hasMessages
                onClicked: view.controller.resetDisplay()
            }
        }
    }

    ColumnLayout {
        visible: view.history
        Layout.fillHeight: visible
        Layout.fillWidth: true
        spacing: 2

        Controls.Label {
            visible: view.savedThreads.count === 0
            Layout.fillWidth: true
            text: view.controller.loadingHistory ? i18n("Loading chats…") : i18n("No saved chats.")
        }

        ListView {
            Layout.fillHeight: true
            Layout.fillWidth: true
            model: view.savedThreads
            clip: true
            Controls.ScrollBar.vertical: Controls.ScrollBar {}

            delegate: Controls.ItemDelegate {
                id: saved
                required property string chatId
                required property string title
                required property string folder
                width: ListView.view.width
                enabled: !view.busy
                contentItem: ColumnLayout {
                    spacing: 2
                    Controls.Label {
                        Layout.fillWidth: true
                        text: saved.title
                        textFormat: Text.PlainText
                        elide: Text.ElideRight
                    }
                    Controls.Label {
                        visible: saved.folder.length > 0
                        Layout.fillWidth: true
                        text: saved.folder
                        textFormat: Text.PlainText
                        elide: Text.ElideLeft
                        opacity: 0.65
                    }
                }
                onClicked: view.controller.openThread(chatId)
            }
        }

        Controls.Button {
            visible: view.controller.historyCursor.length > 0
            text: i18n("More chats")
            enabled: !view.busy
            onClicked: view.controller.listHistory(false)
        }
    }

    Controls.Button {
        visible: !view.history && view.controller.olderCursor.length > 0
        text: i18n("Load older messages")
        enabled: !view.busy
        onClicked: view.controller.loadTurns(view.controller.olderCursor)
    }

    ListView {
        id: conversation
        visible: !view.history && view.showContent
        Layout.fillWidth: true
        Layout.fillHeight: visible
        spacing: Kirigami.Units.largeSpacing
        clip: true
        model: view.messages
        Controls.ScrollBar.vertical: Controls.ScrollBar {}

        onCountChanged: {
            if (atYEnd || count < 3 || view.controller.working)
                Qt.callLater(() => positionViewAtEnd())
        }

        delegate: ColumnLayout {
            id: entry
            required property string speaker
            required property string message
            width: Math.max(0, conversation.width - Kirigami.Units.largeSpacing)
            spacing: 2

            Controls.Label {
                Layout.fillWidth: true
                text: entry.speaker
                font.weight: Font.DemiBold
            }
            Controls.TextArea {
                Layout.fillWidth: true
                readonly property bool isReply: entry.speaker === i18n("Codex")
                textFormat: isReply ? TextEdit.MarkdownText : TextEdit.PlainText
                // Keep model-provided images from loading local or remote resources.
                text: isReply ? entry.message.replace(/!\[/g, "&#33;[").replace(/<(img|link)(?=[\s/>])/gi, "&lt;$1")
                              : entry.message
                readOnly: true
                selectByMouse: true
                wrapMode: TextEdit.Wrap
                padding: 0
                background: null
                onLinkActivated: link => {
                    if (/^https?:\/\//i.test(link))
                        Qt.openUrlExternally(link)
                }
                onTextChanged: {
                    if (conversation.atYEnd)
                        Qt.callLater(() => conversation.positionViewAtEnd())
                }
            }
        }
    }

    RowLayout {
        visible: !view.history && (view.controller.working || (view.settings.showActivity && view.activity.count > 0))
        Layout.fillWidth: true

        Controls.BusyIndicator {
            visible: view.controller.working
            running: visible
            Layout.preferredWidth: Kirigami.Units.iconSizes.small
            Layout.preferredHeight: Layout.preferredWidth
        }
        Controls.Label {
            visible: view.controller.working
            Layout.fillWidth: true
            text: view.controller.approval ? i18n("Waiting for your approval") : i18n("Codex is working…")
            elide: Text.ElideRight
        }
        Controls.ToolButton {
            visible: view.settings.showActivity
            icon.name: "utilities-terminal"
            text: view.controller.activityVisible ? i18n("Hide activity") : i18n("Activity")
            onClicked: view.controller.activityVisible = !view.controller.activityVisible
        }
        IconButton {
            visible: view.controller.working
            enabled: view.controller.turnId.length > 0
            icon.name: "process-stop"
            text: i18n("Stop")
            onClicked: view.controller.stop()
        }
    }

    ListView {
        id: activityView
        visible: !view.history && view.settings.showActivity && view.controller.activityVisible && view.activity.count > 0
        Layout.fillWidth: true
        readonly property real heightLimit: Math.min(Kirigami.Units.gridUnit * 3, view.height * 0.18)
        Layout.preferredHeight: visible ? Math.min(contentHeight, heightLimit) : 0
        Layout.maximumHeight: heightLimit
        Layout.fillHeight: false
        clip: true
        model: view.activity
        spacing: 2
        Controls.ScrollBar.vertical: Controls.ScrollBar {}
        onCountChanged: Qt.callLater(() => positionViewAtEnd())
        delegate: Controls.Label {
            required property string message
            width: Math.max(0, activityView.width - Kirigami.Units.largeSpacing)
            text: message
            textFormat: Text.PlainText
            wrapMode: Text.Wrap
            font.family: "monospace"
            font.pointSize: Kirigami.Theme.smallFont.pointSize
        }
    }

    ColumnLayout {
        visible: view.controller.approval !== null
        Layout.fillWidth: true
        Controls.Label {
            Layout.fillWidth: true
            text: i18n("Codex requests approval")
            font.bold: true
        }
        Controls.ScrollView {
            Layout.fillWidth: true
            Layout.maximumHeight: 96
            Controls.TextArea {
                text: view.controller.approvalDetails(view.controller.approval)
                textFormat: TextEdit.PlainText
                wrapMode: TextEdit.Wrap
                readOnly: true
                selectByMouse: true
            }
        }
        RowLayout {
            Controls.Button {
                text: i18n("Deny")
                onClicked: view.controller.answerApproval(false)
            }
            Controls.Button {
                text: i18n("Allow once")
                enabled: {
                    const request = view.controller.approval
                    return request && !!request.action && (request.method !== "item/commandExecution/requestApproval"
                           || !request.params.availableDecisions || request.params.availableDecisions.includes("accept"))
                }
                onClicked: view.controller.answerApproval(true)
            }
        }
    }

    Controls.Label {
        Layout.fillWidth: true
        visible: view.controller.status.length > 0
        text: view.controller.status
        textFormat: Text.PlainText
        wrapMode: Text.Wrap
        maximumLineCount: 4
        elide: Text.ElideRight
    }

    RowLayout {
        id: composerRow

        Layout.fillWidth: true
        spacing: Kirigami.Units.smallSpacing
        Layout.margins: view.panelMode ? Kirigami.Units.smallSpacing : 0

        Loader {
            sourceComponent: actions
            active: visible
            visible: !view.showHeader && (!view.panelMode || view.hasPanelContent)
        }

        Controls.TextField {
            id: composer
            Layout.fillWidth: true
            Layout.minimumWidth: 100
            placeholderText: i18n("Message Codex…")
            Accessible.name: placeholderText
            maximumLength: 12000
            text: view.panelMode ? view.controller.panelDraft : ""
            selectByMouse: true
            onTextEdited: {
                if (view.panelMode)
                    view.controller.panelDraft = text
            }
            onAccepted: submit()

            function submit() {
                if (view.controller.send(text)) {
                    if (view.panelMode)
                        view.controller.panelDraft = ""
                    else
                        clear()
                }
            }
        }

        Controls.Button {
            visible: view.panelMode || view.settings.showSend
            display: Controls.AbstractButton.IconOnly
            highlighted: true
            icon.name: "document-send"
            text: i18n("Send")
            Accessible.name: text
            Controls.ToolTip.text: text
            Controls.ToolTip.visible: hovered
            enabled: !view.busy && composer.text.trim().length > 0
            onClicked: composer.submit()
        }
    }
}
