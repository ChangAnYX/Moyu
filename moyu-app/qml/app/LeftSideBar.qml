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
    signal projectSelected(string id)
    signal expandRequested()

    navigationItems: [
        { id: "project", leadingText: "01", label: "项目" },
        { id: "setting", leadingText: "02", label: "设定" },
        { id: "outline", leadingText: "03", label: "大纲" },
        { id: "chapter", leadingText: "04", label: "章节" },
        { id: "review", leadingText: "05", label: "审阅" }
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
                text: "当前项目"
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
                DK.ComboBox {
                    id: projectPicker
                    anchors.fill: parent
                    visible: !root.compact
                    model: AppController.projects()
                    textRole: "title"
                    valueRole: "itemId"
                    currentIndex: AppController.currentProjectIndex
                    onActivated: root.projectSelected(currentValue)
                }
                Rectangle {
                    anchors.centerIn: parent
                    width: 38
                    height: 38
                    radius: DK.Theme.controlRadius
                    visible: root.compact
                    color: compactProjectHover.hovered ? DK.Theme.panelHover : DK.Theme.panel
                    border.color: DK.Theme.border
                    Text {
                        anchors.centerIn: parent
                        text: "书"
                        color: DK.Theme.blue
                        font.pixelSize: 14
                        font.bold: true
                    }
                    HoverHandler { id: compactProjectHover }
                    TapHandler { onTapped: root.expandRequested() }
                }
            }
            Text {
                text: "创作流程  /  WORKFLOW"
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
                text: "独立空间  /  INBOX"
                color: DK.Theme.dim
                font.pixelSize: 10
                font.letterSpacing: 1.1
                visible: !root.compact
            }
            Rectangle {
                id: ideasNav
                objectName: "sidebar-nav-ideas"
                Layout.fillWidth: true
                Layout.preferredHeight: 42
                radius: DK.Theme.controlRadius
                color: root.activeModule === "ideas" ? DK.Theme.blue
                     : ideasHover.hovered ? DK.Theme.panelRaised : "transparent"
                Text {
                    anchors.fill: parent
                    anchors.leftMargin: root.compact ? 0 : 12
                    text: root.compact ? "✦" : "✦     灵感收件箱"
                    color: root.activeModule === "ideas" ? DK.Theme.primaryText : DK.Theme.muted
                    font.pixelSize: 13
                    verticalAlignment: Text.AlignVCenter
                    horizontalAlignment: root.compact ? Text.AlignHCenter : Text.AlignLeft
                }
                HoverHandler { id: ideasHover }
                TapHandler { onTapped: root.moduleSelected("ideas") }
            }

            Item { Layout.fillHeight: true }
            DK.Button {
                objectName: "toggleRail"
                Layout.fillWidth: true
                text: root.compact ? "»" : "«  收起侧边栏"
                compact: true
                onClicked: AppController.railVisible = !AppController.railVisible
            }
        }
    }
}
