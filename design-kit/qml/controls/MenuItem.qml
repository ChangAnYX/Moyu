import QtQuick
import QtQuick.Templates as T

T.MenuItem {
    id: control
    implicitWidth: 170
    implicitHeight: 33
    leftPadding: 12
    rightPadding: 12
    hoverEnabled: true
    contentItem: Text {
        text: control.text
        color: control.enabled ? Theme.neutralText : Theme.neutralTextDisabled
        font.pixelSize: 12
        verticalAlignment: Text.AlignVCenter
        elide: Text.ElideRight
        leftPadding: control.checkable ? 18 : 0
        rightPadding: control.subMenu ? 14 : 0
    }
    indicator: Text {
        visible: control.checkable && control.checked
        text: "✓"
        color: Theme.accentSurface
        font.pixelSize: 12
        x: control.leftPadding
        y: (control.height - height) / 2
    }
    arrow: Text {
        visible: control.subMenu !== null
        text: "›"
        color: Theme.neutralTextMuted
        font.pixelSize: 16
        x: control.width - width - control.rightPadding
        y: (control.height - height) / 2
    }
    background: Rectangle {
        color: !control.enabled ? Theme.neutralDisabled
               : control.down ? Theme.neutralPressed
               : control.highlighted ? Theme.neutralHover : "transparent"
        radius: Theme.controlRadius
    }
}

