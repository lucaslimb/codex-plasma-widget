import QtQuick
import QtQuick.Controls as Controls
import org.kde.kcmutils as KCM
import org.kde.kirigami as Kirigami

KCM.SimpleKCM {
    property alias cfg_workspace: workspace.text
    property alias cfg_defaultModel: modelId.text
    property alias cfg_allowWrites: writes.checked
    property alias cfg_askApproval: approval.checked
    property alias cfg_temporary: temporary.checked

    Kirigami.FormLayout {
        Controls.TextField {
            id: workspace
            Kirigami.FormData.label: i18n("Project folder:")
            placeholderText: i18n("Home folder")
        }
        Controls.TextField {
            id: modelId
            Kirigami.FormData.label: i18n("Model ID:")
            placeholderText: i18n("Use Codex default")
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
