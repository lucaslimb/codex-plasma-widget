import QtQuick
import QtQuick.Controls as Controls

Controls.ToolButton {
    display: Controls.AbstractButton.IconOnly
    Accessible.name: text
    Controls.ToolTip.text: text
    Controls.ToolTip.visible: hovered
    Controls.ToolTip.delay: 450
}
