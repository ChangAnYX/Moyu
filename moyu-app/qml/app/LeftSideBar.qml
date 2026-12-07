pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import MoyuApp
import DesignKit as DK

DK.LeftSideBar {
    id: root
    required property var catalog
    objectName: "leftSideBar"

    surfaceColor: AppTheme.sidebar
    selectedColor: AppTheme.blue
    selectedTextColor: AppTheme.primaryText
    textColor: AppTheme.muted
    leadingColor: AppTheme.dim
    hoverColor: AppTheme.panelHover
    border.color: AppTheme.border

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
            Item {
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                Layout.preferredHeight: 40
                Text {
                    anchors.fill: parent
                    visible: !root.compact
                    text: root.catalog.projectTitle
                    color: AppTheme.text
                    font.pixelSize: 13
                    font.bold: true
                    elide: Text.ElideRight
                    verticalAlignment: Text.AlignVCenter
                }
                Text {
                    anchors.centerIn: parent
                    visible: root.compact
                    text: root.catalog.projectTitle.length > 0 ? root.catalog.projectTitle.charAt(0) : "墨"
                    color: AppTheme.blue
                    font.pixelSize: 16
                    font.bold: true
                }
            }
            Text {
                text: qsTr("创作流程  /  WORKFLOW")
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                color: AppTheme.dim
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
                color: AppTheme.borderStrong
            }
            Text {
                Layout.fillWidth: true
                visible: !root.compact
                text: qsTr("独立空间  /  INBOX")
                color: AppTheme.dim
                font.pixelSize: 10
            }
            Rectangle {
                id: ideasNav
                objectName: "sidebar-nav-ideas"
                Layout.fillWidth: true
                Layout.preferredHeight: 42
                radius: AppTheme.controlRadius
                readonly property bool selected: UiState.module === "ideas"
                color: selected ? AppTheme.blue
                     : ideasHover.hovered ? AppTheme.panelHover : "transparent"
                Behavior on color { ColorAnimation { duration: DK.Theme.motionNormal } }
                DK.Icon {
                    x: root.compact ? 0 : 12
                    width: root.compact ? ideasNav.width : 26
                    height: parent.height
                    name: "lightbulb"
                    size: 16
                    color: ideasNav.selected ? AppTheme.primaryText : AppTheme.dim
                }
                Text {
                    x: 48
                    width: Math.max(0, parent.width - x - 12)
                    height: parent.height
                    visible: !root.compact
                    text: qsTr("灵感收件箱")
                    color: ideasNav.selected ? AppTheme.primaryText : AppTheme.muted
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
