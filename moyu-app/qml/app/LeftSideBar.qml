pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import MoyuApp
import DesignKit as DK

DK.LeftSideBar {
    id: root
    objectName: "leftSideBar"
    required property int activeIndex
    signal moduleSelected(string module)

    navigationItems: [
        { id: "project", icon: "project", leadingText: qsTr("项目") },
        { id: "setting", icon: "relationship", leadingText: qsTr("设定") },
        { id: "outline", icon: "bookmarks", leadingText: qsTr("大纲") },
        { id: "chapter", icon: "draw", leadingText: qsTr("章节") },
        { id: "review", icon: "pPSTwoPortrait", leadingText: qsTr("审阅") }
    ]
    selectedIndex: root.activeIndex >= 0 && root.activeIndex < root.navigationItems.length
                   ? root.activeIndex : -1
    itemObjectNamePrefix: "sidebar-nav-"
    indicatorObjectName: "sidebarSelectionIndicator"
    onItemActivated: (itemId, index) => root.moduleSelected(itemId)

    headerContent: Component {
        ColumnLayout {
            width: parent.width
            spacing: 7

            Text {
                text: qsTr("当前项目")
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                color: DK.Theme.dim
                font.pixelSize: 11
                opacity: root.compact ? 0 : 1
                Behavior on opacity {
                    NumberAnimation { duration: Math.round(DK.Theme.motionNormal * 0.75) }
                }
            }
            Item {
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                Layout.preferredHeight: 40
                Text {
                    anchors.fill: parent
                    visible: !root.compact
                    text: AppController.projectTitle
                    color: DK.Theme.text
                    font.pixelSize: 13
                    font.bold: true
                    elide: Text.ElideRight
                    verticalAlignment: Text.AlignVCenter
                }
                Text {
                    anchors.centerIn: parent
                    visible: root.compact
                    text: AppController.projectTitle.length > 0 ? AppController.projectTitle.charAt(0) : "墨"
                    color: DK.Theme.blue
                    font.pixelSize: 16
                    font.bold: true
                }
            }
            Text {
                text: qsTr("创作流程  /  WORKFLOW")
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                color: DK.Theme.dim
                font.pixelSize: 10
                font.letterSpacing: 1.1
                opacity: root.compact ? 0 : 1
                Behavior on opacity {
                    NumberAnimation { duration: Math.round(DK.Theme.motionNormal * 0.75) }
                }
            }
        }
    }

    footerContent: Component {
        ColumnLayout {
            anchors.fill: parent
            spacing: 7

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 1
                color: DK.Theme.borderStrong
            }
            Text {
                Layout.fillWidth: true
                visible: !root.compact
                text: qsTr("独立空间  /  INBOX")
                color: DK.Theme.dim
                font.pixelSize: 10
            }
            Rectangle {
                id: ideasNav
                objectName: "sidebar-nav-ideas"
                Layout.fillWidth: true
                Layout.preferredHeight: 42
                radius: AppTheme.cornerRadius
                readonly property bool selected: AppController.module === "ideas"
                color: selected ? DK.Theme.blue
                     : ideasHover.hovered ? DK.Theme.panelHover : "transparent"
                Behavior on color { ColorAnimation { duration: DK.Theme.motionNormal } }
                DK.Icon {
                    x: root.compact ? 0 : 12
                    width: root.compact ? ideasNav.width : 26
                    height: parent.height
                    name: "lightbulb"
                    size: 16
                    color: ideasNav.selected ? DK.Theme.primaryText : DK.Theme.dim
                }
                Text {
                    x: 48
                    width: Math.max(0, parent.width - x - 12)
                    height: parent.height
                    visible: !root.compact
                    text: qsTr("灵感收件箱")
                    color: ideasNav.selected ? DK.Theme.primaryText : DK.Theme.muted
                    font.pixelSize: 13
                    font.weight: ideasNav.selected ? Font.DemiBold : Font.Normal
                    verticalAlignment: Text.AlignVCenter
                }
                HoverHandler { id: ideasHover }
                TapHandler { onTapped: root.moduleSelected("ideas") }
            }

            Item { Layout.fillHeight: true }
        }
    }

}
