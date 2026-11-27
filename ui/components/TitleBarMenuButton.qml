import QtQuick
import QtQuick.Templates as T
import Moyu
import Moyu.Design

T.Button {
    id: root
    property bool menuVisible: false

    width: 42
    hoverEnabled: true
    padding: 0
    contentItem: Text {
        text: root.text
        color: Appearance.muted
        font.pixelSize: 11
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
    }
    background: Rectangle {
        radius: Appearance.controlRadius
        color: root.hovered || root.menuVisible ? Appearance.panelHover : "transparent"
    }
}
