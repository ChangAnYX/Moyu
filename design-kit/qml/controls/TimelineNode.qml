pragma ComponentBehavior: Bound

import QtQuick

Item {
    id: root

    property bool vertical: true
    property bool active: false
    property bool filled: false
    property bool showTrack: true
    property color activeColor: Theme.accentSurface
    property color inactiveColor: Theme.neutralTextMuted
    property color trackColor: Theme.neutralBorder
    property color activeBorderColor: Theme.accentHover
    property color inactiveBorderColor: Theme.neutralBorder
    property color innerBorderColor: Theme.neutralSurface
    property int markerDiameter: active ? 19 : 17
    property int innerDiameter: 13
    property int markerBorderWidth: active ? 3 : 2
    property int trackThickness: 2
    property real markerOffset: 0
    property real trackStart: 0
    property real trackEnd: vertical ? height : width
    property real trackCrossOffset: vertical ? (width - trackThickness) / 2
                                             : (height - trackThickness) / 2

    implicitWidth: vertical ? markerDiameter : 40
    implicitHeight: vertical ? 40 : markerDiameter

    Rectangle {
        visible: root.showTrack && root.trackEnd > root.trackStart
        x: root.vertical ? root.trackCrossOffset : root.trackStart
        y: root.vertical ? root.trackStart : root.trackCrossOffset
        width: root.vertical ? root.trackThickness : Math.max(0, root.trackEnd - root.trackStart)
        height: root.vertical ? Math.max(0, root.trackEnd - root.trackStart) : root.trackThickness
        color: root.trackColor
    }

    Rectangle {
        id: marker
        x: root.vertical ? (root.width - width) / 2 : root.markerOffset
        y: root.vertical ? root.markerOffset : (root.height - height) / 2
        width: root.markerDiameter
        height: root.markerDiameter
        radius: width / 2
        color: root.filled ? (root.active ? root.activeColor : root.inactiveColor) : "transparent"
        border.color: root.active ? root.activeBorderColor : root.inactiveBorderColor
        border.width: root.markerBorderWidth

        Rectangle {
            visible: !root.filled && root.innerDiameter > 0
            anchors.centerIn: parent
            width: root.innerDiameter
            height: width
            radius: width / 2
            color: root.active ? root.activeColor : root.inactiveColor
            border.color: root.innerBorderColor
            border.width: 3
        }
    }
}
