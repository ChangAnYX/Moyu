import QtQuick
import QtQuick.Controls as QQC
import MoyuApp
import DesignKit as DK

QQC.Button {
    id: root
    property bool menuVisible: false

    width: 50
    hoverEnabled: true
    contentItem: Text {
        text: root.text
        color: DK.Theme.muted
        font.pixelSize: 11
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
    }
    background: Rectangle {
        radius: 0
        color: root.hovered || root.menuVisible ? DK.Theme.panelHover : "transparent"
    }
}

