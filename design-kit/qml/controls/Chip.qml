import QtQuick

Rectangle {
    id: root

    property string text: ""

    property color backgroundColor: Theme.neutralSurface
    property color borderColor: Theme.neutralBorder
    property color contentColor: Theme.neutralTextMuted
    property real controlRadius: Theme.controlRadius
    property int fontSize: 10
    property bool strong: false
    property int horizontalPadding: 6

    implicitWidth: label.implicitWidth + horizontalPadding * 2
    implicitHeight: 22
    radius: Math.min(root.controlRadius, height / 2)
    color: backgroundColor
    border.color: borderColor

    Text {
        id: label
        anchors.centerIn: parent
        text: root.text
        color: root.contentColor
        font.pixelSize: root.fontSize
        font.bold: root.strong
    }
}
