import QtQuick

Rectangle {
    id: root
    property string text: ""
    property color surfaceColor: Theme.neutralSurface
    property color outlineColor: Theme.neutralBorder
    property color textColor: Theme.neutralTextMuted
    property int fontSize: 10
    property bool strong: false
    property int horizontalPadding: 6

    implicitWidth: label.implicitWidth + horizontalPadding * 2
    implicitHeight: 22
    radius: Math.min(Theme.controlRadius, height / 2)
    color: surfaceColor
    border.color: outlineColor

    Text {
        id: label
        anchors.centerIn: parent
        text: root.text
        color: root.textColor
        font.pixelSize: root.fontSize
        font.bold: root.strong
    }
}
