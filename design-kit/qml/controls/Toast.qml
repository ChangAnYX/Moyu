import QtQuick

Rectangle {
    id: root

    property string message: ""
    property color backgroundColor: Theme.neutralHover
    property color borderColor: Theme.neutralBorder
    property color contentColor: Theme.neutralText
    property real panelRadius: Theme.panelRadius
    property int fontSize: 12

    implicitWidth: Math.max(180, label.implicitWidth + 34)
    implicitHeight: 42
    radius: root.panelRadius
    color: root.backgroundColor
    border.color: root.borderColor
    opacity: 0

    Text {
        id: label
        anchors.centerIn: parent
        text: root.message
        color: root.contentColor
        font.pixelSize: root.fontSize
    }
    Behavior on opacity { NumberAnimation { duration: Theme.motionNormal } }
    Timer { id: timer; interval: 2200; onTriggered: root.opacity = 0 }

    function show(text: string): void {
        message = text
        opacity = 1
        timer.restart()
    }
}
