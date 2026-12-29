import QtQuick
import QtQuick.Controls as Controls
import org.kde.kcmutils as KCM
import org.kde.kirigami as Kirigami

KCM.SimpleKCM {
    property alias cfg_minimal: minimal.checked
    property alias cfg_showTitle: titleToggle.checked
    property alias cfg_showActivity: activity.checked
    property alias cfg_showNew: newChat.checked
    property alias cfg_showClear: clearChat.checked
    property alias cfg_showHistory: history.checked
    property alias cfg_showSend: send.checked

    Kirigami.FormLayout {
        Controls.CheckBox {
            id: minimal
            Kirigami.FormData.label: i18n("Layout:")
            text: i18n("Minimalist")
        }
        Controls.CheckBox {
            id: titleToggle
            Kirigami.FormData.label: i18n("Show:")
            text: i18n("Codex title")
        }
        Controls.CheckBox { id: newChat; text: i18n("New chat icon") }
        Controls.CheckBox { id: clearChat; text: i18n("Clear display icon") }
        Controls.CheckBox { id: history; text: i18n("Open saved chat icon") }
        Controls.CheckBox { id: send; text: i18n("Send icon") }
        Controls.CheckBox { id: activity; text: i18n("Agent activity") }
    }
}
