import QtQuick
import QtQuick.Templates as T

T.MenuItem {
    id: control
    implicitWidth: 170
    implicitHeight: Theme.menuItemHeight
    leftPadding: 12
    rightPadding: 12
    hoverEnabled: true
    contentItem: Text {
        text: control.text
        color: control.enabled ? Theme.text : Theme.dim
        font.pixelSize: Theme.scaledFont(12)
        verticalAlignment: Text.AlignVCenter
        elide: Text.ElideRight
        leftPadding: control.checkable ? 18 : 0
        rightPadding: control.subMenu ? 14 : 0
    }
    indicator: Text {
        visible: control.checkable && control.checked
        text: "✓"
        color: Theme.blue
        font.pixelSize: Theme.scaledFont(12)
        x: control.leftPadding
        y: (control.height - height) / 2
    }
    arrow: Text {
        visible: control.subMenu !== null
        text: "›"
        color: Theme.muted
        font.pixelSize: Theme.scaledFont(16)
        x: control.width - width - control.rightPadding
        y: (control.height - height) / 2
    }
    background: Rectangle {
        color: control.down || control.highlighted ? Theme.panelHover : "transparent"
        radius: Theme.controlRadius
    }
}

