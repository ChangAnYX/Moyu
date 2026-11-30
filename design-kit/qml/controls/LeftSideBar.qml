pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts

Rectangle {
    id: root

    // Navigation entries use { id, label, leadingText }.
    property var navigationItems: []
    property int selectedIndex: -1
    property bool compact: false
    property int itemHeight: 42
    property int itemSpacing: 6
    property int horizontalPadding: 11
    property int verticalPadding: 14
    property int sectionSpacing: 7
    property int indicatorWidth: 3
    property int indicatorHeight: 22
    property string itemObjectNamePrefix: ""
    property string indicatorObjectName: ""
    property color surfaceColor: Theme.sidebar
    property color selectedColor: Theme.blue
    property color selectedTextColor: Theme.primaryText
    property color textColor: Theme.muted
    property color leadingColor: Theme.dim
    property color hoverColor: Theme.panelHover
    property Component headerContent: null
    property Component footerContent: null
    signal itemActivated(string itemId, int index)

    readonly property Item selectedItem: root.navigationItems !== null
                                         && root.selectedIndex >= 0
                                         && root.selectedIndex < navigationRepeater.count
                                         ? navigationRepeater.itemAt(root.selectedIndex) : null

    clip: true
    color: surfaceColor
    border.color: Theme.border

    ColumnLayout {
        anchors.fill: parent
        anchors.leftMargin: root.horizontalPadding
        anchors.rightMargin: root.horizontalPadding
        anchors.topMargin: root.verticalPadding
        anchors.bottomMargin: root.verticalPadding
        spacing: root.sectionSpacing

        Loader {
            id: headerLoader
            Layout.fillWidth: true
            Layout.preferredHeight: item ? item.implicitHeight : 0
            sourceComponent: root.headerContent
            visible: root.headerContent !== null
        }

        Item {
            id: navigationSlot
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            Layout.preferredHeight: navigationRepeater.count * root.itemHeight
                                    + Math.max(0, navigationRepeater.count - 1) * root.itemSpacing
            clip: false
            visible: navigationRepeater.count > 0

            Column {
                anchors.fill: parent
                spacing: root.itemSpacing

                Repeater {
                    id: navigationRepeater
                    model: root.navigationItems
                    delegate: Rectangle {
                        id: navigationItem
                        required property int index
                        required property var modelData
                        readonly property bool selected: root.selectedIndex === index

                        objectName: root.itemObjectNamePrefix
                                    ? root.itemObjectNamePrefix + String(modelData.id) : ""
                        width: navigationSlot.width
                        height: root.itemHeight
                        radius: Theme.sidebarItemRadius
                        color: selected ? root.selectedColor : "transparent"
                        scale: navigationTap.pressed ? 0.97 : 1
                        Behavior on color {
                            ColorAnimation { duration: Math.round(Theme.motionNormal * 0.75) }
                        }
                        Behavior on scale {
                            NumberAnimation {
                                duration: Math.round(Theme.motionFast * 0.9)
                                easing.type: Easing.OutCubic
                            }
                        }

                        Rectangle {
                            anchors.fill: parent
                            radius: parent.radius
                            color: root.hoverColor
                            opacity: navigationHover.hovered && !navigationItem.selected ? 0.65 : 0
                            Behavior on opacity {
                                NumberAnimation { duration: Theme.motionFast }
                            }
                        }
                        Text {
                            x: root.compact ? 0 : 12
                            width: root.compact ? navigationItem.width : 26
                            height: parent.height
                            text: navigationItem.modelData.leadingText === undefined
                                  ? "" : String(navigationItem.modelData.leadingText)
                            color: navigationItem.selected ? root.selectedTextColor : root.leadingColor
                            font.pixelSize: Theme.scaledFont(10)
                            horizontalAlignment: root.compact ? Text.AlignHCenter : Text.AlignLeft
                            verticalAlignment: Text.AlignVCenter
                        }
                        Text {
                            x: 48
                            width: Math.max(0, parent.width - x - 12)
                            height: parent.height
                            text: navigationItem.modelData.label === undefined
                                  ? "" : String(navigationItem.modelData.label)
                            color: navigationItem.selected ? root.selectedTextColor : root.textColor
                            font.pixelSize: Theme.scaledFont(13)
                            font.weight: navigationItem.selected ? Font.DemiBold : Font.Normal
                            verticalAlignment: Text.AlignVCenter
                            opacity: root.compact ? 0 : 1
                            visible: opacity > 0
                            Behavior on opacity {
                                NumberAnimation { duration: Math.round(Theme.motionNormal * 0.75) }
                            }
                        }
                        HoverHandler { id: navigationHover }
                        TapHandler {
                            id: navigationTap
                            onTapped: {
                                root.itemActivated(String(navigationItem.modelData.id), navigationItem.index)
                                root.forceActiveFocus()
                            }
                        }
                    }
                }
            }

            Rectangle {
                id: selectionBar
                objectName: root.indicatorObjectName
                visible: root.selectedItem !== null
                z: 2
                x: -root.horizontalPadding
                y: topEdge
                width: root.indicatorWidth
                height: Math.max(0, bottomEdge - topEdge)
                radius: width / 2
                color: root.selectedColor

                readonly property real targetY: root.selectedItem
                                                ? root.selectedItem.y
                                                  + (root.selectedItem.height - root.indicatorHeight) / 2
                                                : 0
                property real topEdge: targetY
                property real bottomEdge: targetY + root.indicatorHeight
                property bool ready: false

                Component.onCompleted: {
                    topEdge = targetY
                    bottomEdge = targetY + root.indicatorHeight
                    ready = true
                }
                onTargetYChanged: if (ready) slideTo(targetY)
                Connections {
                    target: root
                    function onIndicatorHeightChanged(): void {
                        if (selectionBar.ready)
                            selectionBar.slideTo(selectionBar.targetY)
                    }
                }

                function slideTo(position: real): void {
                    if (Math.abs(position - topEdge) < 0.5
                        && Math.abs(bottomEdge - position - root.indicatorHeight) < 0.5)
                        return
                    moveDown.stop()
                    moveUp.stop()
                    if (position > topEdge)
                        moveDown.start()
                    else
                        moveUp.start()
                }

                ParallelAnimation {
                    id: moveDown
                    NumberAnimation {
                        target: selectionBar
                        property: "bottomEdge"
                        to: selectionBar.targetY + root.indicatorHeight
                        duration: Theme.motionSlow
                        easing.type: Easing.OutCubic
                    }
                    NumberAnimation {
                        target: selectionBar
                        property: "topEdge"
                        to: selectionBar.targetY
                        duration: Theme.motionSlow
                        easing.type: Easing.InOutCubic
                    }
                }
                ParallelAnimation {
                    id: moveUp
                    NumberAnimation {
                        target: selectionBar
                        property: "topEdge"
                        to: selectionBar.targetY
                        duration: Theme.motionSlow
                        easing.type: Easing.OutCubic
                    }
                    NumberAnimation {
                        target: selectionBar
                        property: "bottomEdge"
                        to: selectionBar.targetY + root.indicatorHeight
                        duration: Theme.motionSlow
                        easing.type: Easing.InOutCubic
                    }
                }
            }
        }

        Loader {
            Layout.fillWidth: true
            Layout.fillHeight: true
            sourceComponent: root.footerContent
            visible: root.footerContent !== null
        }
    }
}
