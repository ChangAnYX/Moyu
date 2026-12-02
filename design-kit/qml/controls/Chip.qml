import QtQuick

Rectangle {
    id: root
    property string text: ""
    property color surfaceColor: Theme.panelRaised
    property color outlineColor: Theme.border
    property color textColor: Theme.muted
    property int fontSize: 10
    property bool strong: false
    property int horizontalPadding: 6

    implicitWidth: label.implicitWidth + horizontalPadding * 2
    implicitHeight: 22
    radius: Math.min(Theme.radius, height / 2)
    color: surfaceColor
    border.color: outlineColor

    Text {
        id: label
        anchors.centerIn: parent
        text: root.text
        color: root.textColor
        font.pixelSize: Theme.scaledFont(root.fontSize)
        font.bold: root.strong
    }
}
