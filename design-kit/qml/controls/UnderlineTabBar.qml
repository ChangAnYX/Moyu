pragma ComponentBehavior: Bound

import QtQuick

Item {
    id: root

    property var model: []
    property int currentIndex: 0
    property int spacing: 18
    property int tabHeight: 38
    property color contentColor: Theme.neutralText
    property color contentMutedColor: Theme.neutralTextMuted
    property color accentColor: Theme.accentSurface
    property int fontSize: 12

    signal activated(int index)

    property Item selectedTab: null
    function updateSelectedTab(): void {
        selectedTab = currentIndex >= 0 && currentIndex < tabRepeater.count
                      ? tabRepeater.itemAt(currentIndex) : null
    }
    onCurrentIndexChanged: updateSelectedTab()
    onSelectedTabChanged: if (!selectionLine.ready) Qt.callLater(selectionLine.initialize)

    implicitWidth: tabs.implicitWidth
    implicitHeight: tabHeight

    Row {
        id: tabs
        anchors.left: parent.left
        anchors.top: parent.top
        spacing: root.spacing
        onPositioningComplete: Qt.callLater(selectionLine.initialize)
        Repeater {
            id: tabRepeater
            model: root.model
            onItemAdded: (index, item) => {
                if (index === root.currentIndex) root.selectedTab = item
            }
            onItemRemoved: (index, item) => {
                if (item === root.selectedTab) root.updateSelectedTab()
            }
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
                    color: root.currentIndex === tab.index ? root.contentColor : root.contentMutedColor
                    font.pixelSize: root.fontSize
                    font.bold: true
                    verticalAlignment: Text.AlignVCenter
                    horizontalAlignment: Text.AlignHCenter
                    Behavior on color { ColorAnimation { duration: Theme.motionNormal } }
                }
                background: Item {}
                Rectangle {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    height: 2
                    color: root.accentColor
                    visible: !selectionLine.ready && root.currentIndex === tab.index
                }
            }
        }
    }

    Rectangle {
        id: selectionLine
        objectName: "underlineSelectionLine"
        visible: ready && root.selectedTab !== null
        x: leftEdge
        y: tabs.y + root.tabHeight - height
        width: Math.max(0, rightEdge - leftEdge)
        height: 2
        color: root.accentColor

        readonly property real targetX: tabs.x + (root.selectedTab ? root.selectedTab.x : 0)
        readonly property real targetRight: targetX + (root.selectedTab ? root.selectedTab.width : 0)
        property real leftEdge: targetX
        property real rightEdge: targetRight
        property bool ready: false

        function initialize(): void {
            if (ready || !root.selectedTab) return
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
