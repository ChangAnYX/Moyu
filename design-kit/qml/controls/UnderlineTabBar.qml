pragma ComponentBehavior: Bound

import QtQuick

Item {
    id: root
    property var model: []
    property int currentIndex: 0
    property int spacing: 18
    property int tabHeight: 38
    signal activated(int index)

    readonly property Item selectedTab: root.model !== null && root.currentIndex >= 0
                                        && root.currentIndex < tabRepeater.count
                                        ? tabRepeater.itemAt(root.currentIndex) : null

    implicitWidth: tabs.implicitWidth
    implicitHeight: tabHeight

    Row {
        id: tabs
        anchors.left: parent.left
        anchors.top: parent.top
        spacing: root.spacing
        Repeater {
            id: tabRepeater
            model: root.model
            delegate: Button {
                id: tab
                required property int index
                required property var modelData
                text: String(modelData)
                height: root.tabHeight
                implicitWidth: label.implicitWidth + 4
                padding: 0
                hoverEnabled: true
                onClicked: root.activated(index)
                contentItem: Text {
                    id: label
                    text: tab.text
                    color: root.currentIndex === tab.index ? Theme.accentText : Theme.muted
                    font.pixelSize: Theme.scaledFont(12)
                    font.bold: true
                    verticalAlignment: Text.AlignVCenter
                    horizontalAlignment: Text.AlignHCenter
                    Behavior on color { ColorAnimation { duration: Theme.motionNormal } }
                }
                background: Item {}
            }
        }
    }

    Rectangle {
        id: selectionLine
        visible: root.selectedTab !== null
        x: leftEdge
        y: tabs.y + root.tabHeight - height
        width: Math.max(0, rightEdge - leftEdge)
        height: 2
        color: Theme.blue

        readonly property real targetX: tabs.x + (root.selectedTab ? root.selectedTab.x : 0)
        readonly property real targetRight: targetX + (root.selectedTab ? root.selectedTab.width : 0)
        property real leftEdge: targetX
        property real rightEdge: targetRight
        property bool ready: false

        Component.onCompleted: {
            leftEdge = targetX
            rightEdge = targetRight
            ready = true
        }
        onTargetXChanged: if (ready) slideTo(targetX)
        onTargetRightChanged: if (ready) slideTo(targetX)

        function slideTo(position: real): void {
            if (Math.abs(position - leftEdge) < 0.5
                && Math.abs(targetRight - rightEdge) < 0.5)
                return
            moveRight.stop()
            moveLeft.stop()
            if (position > leftEdge)
                moveRight.start()
            else
                moveLeft.start()
        }

        ParallelAnimation {
            id: moveRight
            NumberAnimation {
                target: selectionLine
                property: "rightEdge"
                to: selectionLine.targetRight
                duration: Theme.motionSlow
                easing.type: Easing.OutCubic
            }
            NumberAnimation {
                target: selectionLine
                property: "leftEdge"
                to: selectionLine.targetX
                duration: Theme.motionSlow
                easing.type: Easing.InOutCubic
            }
        }
        ParallelAnimation {
            id: moveLeft
            NumberAnimation {
                target: selectionLine
                property: "leftEdge"
                to: selectionLine.targetX
                duration: Theme.motionSlow
                easing.type: Easing.OutCubic
            }
            NumberAnimation {
                target: selectionLine
                property: "rightEdge"
                to: selectionLine.targetRight
                duration: Theme.motionSlow
                easing.type: Easing.InOutCubic
            }
        }
    }
}
