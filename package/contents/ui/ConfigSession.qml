import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as Controls
import org.kde.kcmutils as KCM
import org.kde.kirigami as Kirigami

KCM.SimpleKCM {
    id: page

    property alias cfg_workspace: workspace.text
    property string cfg_defaultModel: ""
    property alias cfg_allowWrites: writes.checked
    property alias cfg_askApproval: approval.checked
    property alias cfg_temporary: temporary.checked

    property bool loadingModels: false
    property string modelError: ""
    property var availableModels: []
    readonly property var modelOptions: {
        const options = [{label: i18n("Use Codex default"), value: ""}, ...availableModels]
        if (cfg_defaultModel && !options.some(option => option.value === cfg_defaultModel))
            options.push({label: i18n("Current selection (%1)", cfg_defaultModel), value: cfg_defaultModel})
        return options
    }

    function showModelError(message) {
        modelError = message
        loadingModels = false
    }

    function loadModels() {
        modelError = ""
        loadingModels = true
        const models = []

        function loadPage(cursor) {
            const params = {limit: 50, includeHidden: false}
            if (cursor)
                params.cursor = cursor
            backend.call("model/list", params, result => {
                for (const model of result.data) {
                    const value = model.model || model.id
                    if (value && !models.some(option => option.value === value))
                        models.push({label: model.displayName || value, value: value})
                }
                if (result.nextCursor) {
                    loadPage(result.nextCursor)
                } else {
                    loadingModels = false
                    availableModels = models
                }
            }, showModelError)
        }

        loadPage("")
    }

    Component.onCompleted: Qt.callLater(loadModels)

    CodexConnection {
        id: backend

        active: page.loadingModels
        onFailed: message => {
            if (page.loadingModels)
                page.showModelError(message)
        }
        onServerRequest: request => backend.respond(request.id, null, {
            code: -32601, message: "Interactive requests are unavailable in the model picker."
        })
    }

    Kirigami.FormLayout {
        Controls.TextField {
            id: workspace
            Kirigami.FormData.label: i18n("Project folder:")
            placeholderText: i18n("Home folder")
        }
        RowLayout {
            Kirigami.FormData.label: i18n("Model:")

            Controls.ComboBox {
                id: modelPicker

                Layout.fillWidth: true
                textRole: "label"
                valueRole: "value"
                model: page.modelOptions
                currentIndex: page.modelOptions.findIndex(option => option.value === page.cfg_defaultModel)
                onActivated: index => page.cfg_defaultModel = valueAt(index)
            }
            IconButton {
                icon.name: "view-refresh"
                text: i18n("Refresh models")
                enabled: !page.loadingModels
                onClicked: page.loadModels()
            }
        }
        Controls.Label {
            visible: page.loadingModels || page.modelError.length > 0
            text: page.loadingModels ? i18n("Loading available models…")
                                     : i18n("Could not load models. %1", page.modelError)
            textFormat: Text.PlainText
            wrapMode: Text.WordWrap
        }
        Controls.CheckBox {
            id: writes
            Kirigami.FormData.label: i18n("Filesystem:")
            text: i18n("Allow workspace edits")
        }
        Controls.CheckBox {
            id: approval
            Kirigami.FormData.label: i18n("Approvals:")
            text: i18n("Ask me when Codex requests approval")
        }
        Controls.CheckBox {
            id: temporary
            Kirigami.FormData.label: i18n("History:")
            text: i18n("Use disposable sessions")
        }
        Controls.Label {
            text: i18n("Session settings apply when starting or reopening a chat.")
            wrapMode: Text.WordWrap
        }
    }
}
