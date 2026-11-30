import QtQuick

Rectangle {
    id: root
    property string message: ""
    implicitWidth: Math.max(180, label.implicitWidth + 34)
    implicitHeight: 42
    radius: Theme.controlRadius
    color: Theme.panelHover
    border.color: Theme.borderStrong
    opacity: 0

    Text {
        id: label
        anchors.centerIn: parent
        text: root.message
        color: Theme.text
        font.pixelSize: Theme.scaledFont(12)
    }
    Behavior on opacity { NumberAnimation { duration: Theme.motionNormal } }
    Timer { id: timer; interval: 2200; onTriggered: root.opacity = 0 }

    function show(text: string): void {
        message = text
        opacity = 1
        timer.restart()
    }
}
