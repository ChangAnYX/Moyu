pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import MoyuApp
import DesignKit as DK

DK.LeftSideBar {
    id: root
    required property var catalog
    objectName: "leftSideBar"

    backgroundColor: AppTheme.surfaceContainerLowest
    selectedBackgroundColor: AppTheme.accent
    selectedContentColor: AppTheme.textOnAccent
    contentMutedColor: AppTheme.textSecondary
    contentDisabledColor: AppTheme.textTertiary
    backgroundHoverColor: AppTheme.surfaceContainerHighest
    borderColor: AppTheme.outlineVariant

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
            spacing: AppTheme.spacingSm
            Item {
                Layout.fillWidth: true
                Layout.minimumWidth: AppTheme.spacingNone
                Layout.preferredHeight: 40
                Text {
                    anchors.fill: parent
                    visible: !root.compact
                    text: root.catalog.projectTitle
                    color: AppTheme.textPrimary
                    font.pixelSize: AppTheme.fontSizeTitle4
                    font.bold: true
                    elide: Text.ElideRight
                    verticalAlignment: Text.AlignVCenter
                }
                Text {
                    anchors.centerIn: parent
                    visible: root.compact
                    text: root.catalog.projectTitle.length > 0 ? root.catalog.projectTitle.charAt(0) : "墨"
                    color: AppTheme.accent
                    font.pixelSize: AppTheme.fontSizeTitle2
                    font.bold: true
                }
            }
            Text {
                text: qsTr("创作流程  /  WORKFLOW")
                Layout.fillWidth: true
                Layout.minimumWidth: AppTheme.spacingNone
                color: AppTheme.textTertiary
                font.pixelSize: AppTheme.fontSizeCaption
                font.letterSpacing: AppTheme.labelLetterSpacing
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
            spacing: AppTheme.spacingSm

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: AppTheme.dividerWidth
                color: AppTheme.outline
            }
            Text {
                Layout.fillWidth: true
                visible: !root.compact
                text: qsTr("独立空间  /  INBOX")
                color: AppTheme.textTertiary
                font.pixelSize: AppTheme.fontSizeCaption
            }
            Rectangle {
                id: ideasNav
                objectName: "sidebar-nav-ideas"
                Layout.fillWidth: true
                Layout.preferredHeight: 42
                radius: AppTheme.controlRadius
                readonly property bool selected: UiState.module === "ideas"
                color: selected ? AppTheme.accent
                     : ideasHover.hovered ? AppTheme.surfaceContainerHighest : AppTheme.transparent
                Behavior on color { ColorAnimation { duration: DK.Theme.motionNormal } }
                DK.Icon {
                    x: root.compact ? AppTheme.spacingNone : AppTheme.spacingMd
                    width: root.compact ? ideasNav.width : 26
                    height: parent.height
                    name: "lightbulb"
                    size: AppTheme.iconSizeSm
                    color: ideasNav.selected ? AppTheme.textOnAccent : AppTheme.textTertiary
                }
                Text {
                    x: 48
                    width: Math.max(AppTheme.spacingNone, parent.width - x - AppTheme.spacingMd)
                    height: parent.height
                    visible: !root.compact
                    text: qsTr("灵感收件箱")
                    color: ideasNav.selected ? AppTheme.textOnAccent : AppTheme.textSecondary
                    font.pixelSize: AppTheme.fontSizeTitle4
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
