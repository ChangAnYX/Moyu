import QtQuick
import QtQuick.Templates as T

T.CheckBox {
    id: control
    implicitHeight: 26
    implicitWidth: indicator.width + spacing + contentItem.implicitWidth + leftPadding + rightPadding
    spacing: 7
    hoverEnabled: true
    indicator: Rectangle {
        implicitWidth: 17
        implicitHeight: 17
        x: control.leftPadding
        y: (control.height - height) / 2
        radius: Math.min(Theme.radius, 4)
        color: control.checked ? Theme.blue : Theme.panelRaised
        border.width: control.checked ? 0 : 1
        border.color: Theme.borderStrong
        Text {
            anchors.centerIn: parent
            text: "✓"
            color: Theme.primaryText
            font.pixelSize: Theme.scaledFont(12)
            visible: control.checked
        }
    }
    contentItem: Text {
        text: control.text
        color: control.enabled ? Theme.text : Theme.dim
        font: control.font
        verticalAlignment: Text.AlignVCenter
        leftPadding: control.indicator.width + control.spacing
    }
}
