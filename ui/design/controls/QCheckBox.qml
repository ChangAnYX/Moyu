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
        radius: Appearance.isSharp ? 2 : 4
        color: control.checked ? Appearance.blue : Appearance.panelRaised
        border.width: control.checked ? 0 : 1
        border.color: Appearance.borderStrong
        Text {
            anchors.centerIn: parent
            text: "✓"
            color: Appearance.primaryText
            font.pixelSize: 12
            visible: control.checked
        }
    }
    contentItem: Text {
        text: control.text
        color: control.enabled ? Appearance.text : Appearance.dim
        font: control.font
        verticalAlignment: Text.AlignVCenter
        leftPadding: control.indicator.width + control.spacing
    }
}
