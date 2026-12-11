pragma ComponentBehavior: Bound

import QtQuick

Item {
    id: root

    property var model: []
    property int currentIndex: 0
    property int tabHeight: 30
    property int minimumTabWidth: 0
    property int tabPadding: 12
    property int inset: 2
    property string tabObjectNamePrefix: ""
    property color backgroundColor: Theme.neutralSurface
    property color selectedBackgroundColor: Theme.accentSurface
    property color selectedContentColor: Theme.accentText
    property color contentColor: Theme.neutralText
    property color borderColor: Theme.neutralBorder
    property color backgroundHoverColor: Theme.neutralHover
    property real controlRadius: Theme.controlRadius

    signal activated(int index)

    property Item selectedTab: null
    function updateSelectedTab(): void {
        selectedTab = currentIndex >= 0 && currentIndex < tabRepeater.count
                      ? tabRepeater.itemAt(currentIndex) : null
    }
    onCurrentIndexChanged: updateSelectedTab()
    onSelectedTabChanged: if (!selection.ready) Qt.callLater(selection.initialize)

    implicitWidth: tabs.implicitWidth + inset * 2
    implicitHeight: tabHeight + inset * 2

    Rectangle {
        anchors.fill: parent
        radius: root.controlRadius
        color: root.backgroundColor
        border.color: root.borderColor
    }

    Rectangle {
        id: selection
        objectName: "segmentedSelection"
        visible: ready && root.selectedTab !== null
        x: targetX
        anchors.verticalCenter: parent.verticalCenter
        width: root.selectedTab ? root.selectedTab.width : 0
        height: root.tabHeight
        radius: root.controlRadius
        color: root.selectedBackgroundColor

        readonly property real targetX: tabs.x + (root.selectedTab ? root.selectedTab.x : 0)
        property bool ready: false
        function initialize(): void {
            if (ready || !root.selectedTab || root.selectedTab.width <= 0) return
            x = targetX
            width = root.selectedTab.width
            ready = true
        }
        Behavior on x {
            enabled: selection.ready
            NumberAnimation { id: xAnim; duration: Theme.motionSlow; easing.type: Easing.OutCubic }
        }
        Behavior on width {
            enabled: selection.ready
            NumberAnimation { id: widthAnim; duration: Theme.motionSlow; easing.type: Easing.OutCubic }
        }
    }

    Row {
        id: tabs
        x: root.inset
        anchors.verticalCenter: parent.verticalCenter
        spacing: 3
        z: 1
        onPositioningComplete: Qt.callLater(selection.initialize)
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

                objectName: root.tabObjectNamePrefix ? root.tabObjectNamePrefix + index : ""
                text: String(modelData)
                height: root.tabHeight
                implicitWidth: Math.max(root.minimumTabWidth, labelMetrics.width + root.tabPadding * 2)
                padding: 0
                hoverEnabled: true
                onClicked: root.activated(index)
                primary: root.currentIndex === tab.index
                contentColor: root.contentColor
                primaryContentColor: root.selectedContentColor
                TextMetrics {
                    id: labelMetrics
                    text: tab.text
                    font.pixelSize: tab.font.pixelSize
                }
                background: Rectangle {
                    radius: root.controlRadius
                    color: widthAnim.running || xAnim.running ? "transparent"
                        : root.currentIndex === tab.index && !selection.ready ? root.selectedBackgroundColor
                        : tab.hovered && root.currentIndex !== tab.index
                        ? root.backgroundHoverColor : "transparent"
                }
            }
        }
    }
}
