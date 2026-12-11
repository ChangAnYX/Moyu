import QtQuick
import QtQuick.Templates as T

T.CheckBox {
    id: control

    property color accentColor: Theme.accentSurface
    property color accentDisabledColor: Theme.accentDisabled
    property color accentContentColor: Theme.accentText
    property color accentDisabledContentColor: Theme.accentTextDisabled
    property color backgroundColor: Theme.neutralSurface
    property color backgroundHoverColor: Theme.neutralHover
    property color backgroundPressedColor: Theme.neutralPressed
    property color backgroundDisabledColor: Theme.neutralDisabled
    property color borderColor: Theme.neutralBorder
    property color contentColor: Theme.neutralText
    property color contentDisabledColor: Theme.neutralTextDisabled
    property real controlRadius: Theme.controlRadius
    property int iconSize: 12

    implicitHeight: 26
    implicitWidth: indicator.width + spacing + contentItem.implicitWidth + leftPadding + rightPadding
    spacing: 7
    hoverEnabled: true
    indicator: Rectangle {
        implicitWidth: 17
        implicitHeight: 17
        x: control.leftPadding
        y: (control.height - height) / 2
        radius: Math.min(control.controlRadius, 4)
        color: !control.enabled ? (control.checked ? control.accentDisabledColor : control.backgroundDisabledColor)
               : control.checked ? control.accentColor
               : control.down ? control.backgroundPressedColor
               : control.hovered ? control.backgroundHoverColor : control.backgroundColor
        border.width: control.checked ? 0 : 1
        border.color: control.borderColor
        Text {
            anchors.centerIn: parent
            text: "✓"
            color: control.enabled ? control.accentContentColor : control.accentDisabledContentColor
            font.pixelSize: iconSize
            visible: control.checked
        }
    }
    contentItem: Text {
        text: control.text
        color: control.enabled ? control.contentColor : control.contentDisabledColor
        font: control.font
        verticalAlignment: Text.AlignVCenter
        leftPadding: control.indicator.width + control.spacing
    }
}
