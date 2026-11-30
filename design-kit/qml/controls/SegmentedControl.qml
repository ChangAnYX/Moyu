pragma ComponentBehavior: Bound

import QtQuick

Item {
    id: root
    property var model: []
    property int currentIndex: 0
    property int tabHeight: 30
    property int minimumTabWidth: 0
    property int tabPadding: 12
    property int inset: 3
    property string tabObjectNamePrefix: ""
    property color surfaceColor: Theme.segmentedSurface
    property color selectedColor: Theme.segmentedSelected
    property color selectedTextColor: Theme.text
    property color unselectedTextColor: Theme.muted
    signal activated(int index)

    readonly property Item selectedTab: root.model !== null && root.currentIndex >= 0
                                        && root.currentIndex < tabRepeater.count
                                        ? tabRepeater.itemAt(root.currentIndex) : null

    implicitWidth: tabs.implicitWidth + inset * 2
    implicitHeight: tabHeight + inset * 2

    Rectangle {
        anchors.fill: parent
        radius: Theme.segmentedRadius
        color: root.surfaceColor
        border.color: Theme.border
    }

    Rectangle {
        id: selection
        visible: root.selectedTab !== null
        x: tabs.x + (root.selectedTab ? root.selectedTab.x : 0)
        anchors.verticalCenter: parent.verticalCenter
        width: root.selectedTab ? root.selectedTab.width : 0
        height: root.tabHeight
        radius: Theme.segmentedRadius
        color: root.selectedColor

        property bool ready: false
        Component.onCompleted: ready = true
        Behavior on x {
            enabled: selection.ready
            NumberAnimation { duration: Theme.motionSlow; easing.type: Easing.OutCubic }
        }
        Behavior on width {
            enabled: selection.ready
            NumberAnimation { duration: Theme.motionSlow; easing.type: Easing.OutCubic }
        }
    }

    Row {
        id: tabs
        x: root.inset
        anchors.verticalCenter: parent.verticalCenter
        spacing: 3
        z: 1
        Repeater {
            id: tabRepeater
            model: root.model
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
                TextMetrics {
                    id: labelMetrics
                    text: tab.text
                    font.pixelSize: Theme.scaledFont(11)
                    font.bold: true
                }
                contentItem: Text {
                    id: label
                    text: tab.text
                    color: root.currentIndex === tab.index ? root.selectedTextColor : root.unselectedTextColor
                    font.pixelSize: Theme.scaledFont(11)
                    font.bold: root.currentIndex === tab.index
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    Behavior on color { ColorAnimation { duration: Theme.motionNormal } }
                }
                background: Rectangle {
                    radius: Theme.segmentedRadius
                    color: Theme.segmentedHover
                    opacity: tab.hovered && root.currentIndex !== tab.index ? 1 : 0
                    Behavior on opacity { NumberAnimation { duration: Theme.motionFast } }
                }
            }
        }
    }
}
