import QtQuick
import QtQuick.Templates as T

T.MenuItem {
    id: control

    property color contentColor: Theme.neutralText
    property color contentDisabledColor: Theme.neutralTextDisabled
    property color accentColor: Theme.accentSurface
    property color contentMutedColor: Theme.neutralTextMuted
    property color backgroundDisabledColor: Theme.neutralDisabled
    property color backgroundPressedColor: Theme.neutralPressed
    property color backgroundHoverColor: Theme.neutralHover
    property real controlRadius: Theme.controlRadius

    implicitWidth: 170
    implicitHeight: 33
    leftPadding: 12
    rightPadding: 12
    hoverEnabled: true
    contentItem: Text {
        text: control.text
        color: control.enabled ? control.contentColor : control.contentDisabledColor
        font.pixelSize: 12
        verticalAlignment: Text.AlignVCenter
        elide: Text.ElideRight
        leftPadding: control.checkable ? 18 : 0
        rightPadding: control.subMenu ? 14 : 0
    }
    indicator: Text {
        visible: control.checkable && control.checked
        text: "✓"
        color: control.accentColor
        font.pixelSize: 12
        x: control.leftPadding
        y: (control.height - height) / 2
    }
    arrow: Text {
        visible: control.subMenu !== null
        text: "›"
        color: control.contentMutedColor
        font.pixelSize: 16
        x: control.width - width - control.rightPadding
        y: (control.height - height) / 2
    }
    background: Rectangle {
        color: !control.enabled ? control.backgroundDisabledColor
               : control.down ? control.backgroundPressedColor
               : control.highlighted ? control.backgroundHoverColor : "transparent"
        radius: control.controlRadius
    }
}

