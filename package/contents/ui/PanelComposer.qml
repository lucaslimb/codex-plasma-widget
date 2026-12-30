import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PlasmaComponents

PlasmaComponents.ToolButton {
    id: launcher

    required property var controller
    required property bool vertical

    text: i18n("Codex")
    icon.name: "document-edit"
    display: vertical ? Controls.AbstractButton.IconOnly : Controls.AbstractButton.TextBesideIcon
    Accessible.name: text
    Controls.ToolTip.text: i18n("Open the Codex message box")
    Controls.ToolTip.visible: hovered

    Layout.preferredWidth: vertical ? Kirigami.Units.gridUnit * 2 : implicitWidth
    Layout.preferredHeight: vertical ? Kirigami.Units.gridUnit * 2 : implicitHeight

    onClicked: controller.openPanelChat()
}
