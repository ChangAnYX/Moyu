import QtQuick

Rectangle {
    id: root
    property bool active: false
    property bool filled: false
    property color tone: Theme.blue
    property color inactiveTone: Theme.muted
    property color activeBorder: Theme.selectionBorder
    property color inactiveBorder: Theme.borderStrong
    property int diameter: active ? 19 : 17
    property int innerDiameter: 13

    width: diameter
    height: diameter
    radius: diameter / 2
    color: filled ? (active ? tone : inactiveTone) : "transparent"
    border.color: active ? activeBorder : inactiveBorder
    border.width: active ? 3 : 2

    Rectangle {
        visible: !root.filled && root.innerDiameter > 0
        anchors.centerIn: parent
        width: root.innerDiameter
        height: width
        radius: width / 2
        color: root.active ? root.tone : root.inactiveTone
        border.color: Theme.inputBackground
        border.width: 3
    }
}
