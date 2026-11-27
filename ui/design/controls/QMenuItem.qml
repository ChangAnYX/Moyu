import QtQuick
import QtQuick.Templates as T

T.MenuItem {
    id: control
    implicitWidth: 170
    implicitHeight: Appearance.menuItemHeight
    leftPadding: 12
    rightPadding: 12
    hoverEnabled: true
    contentItem: Text {
        text: control.text
        color: control.enabled ? Appearance.text : Appearance.dim
        font.pixelSize: 12
        verticalAlignment: Text.AlignVCenter
        elide: Text.ElideRight
        leftPadding: control.checkable ? 18 : 0
        rightPadding: control.subMenu ? 14 : 0
    }
    indicator: Text {
        visible: control.checkable && control.checked
        text: "✓"
        color: Appearance.blue
        font.pixelSize: 12
        x: control.leftPadding
        y: (control.height - height) / 2
    }
    arrow: Text {
        visible: control.subMenu !== null
        text: "›"
        color: Appearance.muted
        font.pixelSize: 16
        x: control.width - width - control.rightPadding
        y: (control.height - height) / 2
    }
    background: Rectangle {
        color: control.down || control.highlighted ? Appearance.panelHover : "transparent"
        radius: Appearance.controlRadius
    }
}
