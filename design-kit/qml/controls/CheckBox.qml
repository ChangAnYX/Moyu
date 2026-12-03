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
        radius: Math.min(Theme.controlRadius, 4)
        color: !control.enabled ? (control.checked ? Theme.accentDisabled : Theme.neutralDisabled)
               : control.checked ? Theme.accentSurface
               : control.down ? Theme.neutralPressed
               : control.hovered ? Theme.neutralHover : Theme.neutralSurface
        border.width: control.checked ? 0 : 1
        border.color: Theme.neutralBorder
        Text {
            anchors.centerIn: parent
            text: "✓"
            color: control.enabled ? Theme.accentText : Theme.accentTextDisabled
            font.pixelSize: 12
            visible: control.checked
        }
    }
    contentItem: Text {
        text: control.text
        color: control.enabled ? Theme.neutralText : Theme.neutralTextDisabled
        font: control.font
        verticalAlignment: Text.AlignVCenter
        leftPadding: control.indicator.width + control.spacing
    }
}
