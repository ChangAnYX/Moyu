pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import MoyuApp
import DesignKit as DK

Item {
    id: root
    required property var catalog
    objectName: "welcomePage"
    signal projectOpened(string id)
    signal createRequested()
    property int viewIndex: 0

    ColumnLayout {
        anchors.centerIn: parent
        width: Math.min(1160, parent.width - 64)
        height: Math.min(720, parent.height - 64)
        spacing: AppTheme.spacingMd

        ColumnLayout {
            Layout.fillWidth: true
            spacing: AppTheme.spacingSm
            Text {
                text: qsTr("墨语")
                color: AppTheme.textPrimary
                font.pixelSize: AppTheme.fontSizeDisplay
                font.bold: true
            }
        }

        DK.UnderlineTabBar {
            Layout.fillWidth: true
            Layout.preferredHeight: 40
            model: [qsTr("作品"), qsTr("灵感收件箱")]
            currentIndex: root.viewIndex
            onActivated: index => root.viewIndex = index
        }

        RowLayout {
            visible: root.catalog.loadError !== ""
            Layout.fillWidth: true
            Text {
                Layout.fillWidth: true
                text: root.catalog.loadError
                color: AppTheme.errorColor
                wrapMode: Text.Wrap
            }
            DK.Button { text: qsTr("重试"); onClicked: root.catalog.reload() }
        }

        RowLayout {
            visible: root.viewIndex === 0
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: AppTheme.spacingXl + AppTheme.spacingXl

            ColumnLayout {
                Layout.preferredWidth: 250
                Layout.maximumWidth: 250
                Layout.alignment: Qt.AlignTop
                spacing: AppTheme.spacingSm

                Item { Layout.preferredHeight: 30 }

                DK.Button {
                    objectName: "welcomeContinue"
                    Layout.fillWidth: true
                    iconName: "edit"
                    text: qsTr("继续写作")
                    primary: true
                    enabled: projectList.count > 0 && UiState.currentProjectId !== ""
                    onClicked: root.projectOpened(UiState.currentProjectId)
                }
                DK.Button {
                    objectName: "welcomeNewProject"
                    Layout.fillWidth: true
                    iconName: "add"
                    text: qsTr("新建作品")
                    onClicked: root.createRequested()
                }
                DK.Button {
                    objectName: "welcomeIdeas"
                    Layout.fillWidth: true
                    iconName: "lightbulb"
                    text: qsTr("灵感收件箱")
                    onClicked: root.viewIndex = 1
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: AppTheme.spacingSm
                RowLayout {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 30
                    Text {
                        text: qsTr("作品")
                        color: AppTheme.textPrimary
                        font.pixelSize: AppTheme.fontSizeTitle3
                        font.bold: true
                        Layout.fillWidth: true
                    }
                    Text {
                        text: projectList.count + qsTr(" 部")
                        color: AppTheme.textTertiary
                        font.pixelSize: AppTheme.fontSizeBodySmall
                    }
                }
                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: AppTheme.dividerWidth
                    color: AppTheme.outlineVariant
                }
                ListView {
                    id: projectList
                    objectName: "welcomeProjectList"
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    model: root.catalog.projects()
                    clip: true
                    spacing: AppTheme.spacingXs
                    delegate: Rectangle {
                        id: projectRow
                        objectName: "welcomeProjectRow-" + itemId
                        required property string itemId
                        required property string title
                        required property string subtitle
                        width: projectList.width
                        height: 66
                        radius: AppTheme.radiusSm
                        color: projectHover.hovered ? AppTheme.surfaceContainerHighest : AppTheme.transparent

                        HoverHandler {
                            id: projectHover
                        }

                        // Keep this behind the row's action controls so their MouseAreas
                        // receive clicks and can own the pointing-hand cursor.
                        MouseArea {
                            id: projectMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: root.projectOpened(projectRow.itemId)
                        }

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: AppTheme.spacingMd
                            anchors.rightMargin: AppTheme.spacingMd
                            spacing: AppTheme.spacingMd
                            DK.Icon {
                                name: "document"
                                size: AppTheme.iconSizeSm
                                color: AppTheme.accent
                            }
                            ColumnLayout {
                                Layout.fillWidth: true
                                Layout.minimumWidth: AppTheme.spacingNone
                                spacing: AppTheme.spacingXs
                                Text {
                                    Layout.fillWidth: true
                                    text: projectRow.title
                                    color: AppTheme.textPrimary
                                    font.pixelSize: AppTheme.fontSizeTitle4
                                    font.bold: true
                                    elide: Text.ElideRight
                                }
                                Text {
                                    Layout.fillWidth: true
                                    text: projectRow.subtitle.length > 0 ? projectRow.subtitle : qsTr("未设置类型")
                                    color: AppTheme.textSecondary
                                    font.pixelSize: AppTheme.fontSizeBodySmall
                                    elide: Text.ElideRight
                                }
                            }
                            DK.Icon {
                                name: "chevronRight"
                                size: AppTheme.iconSizeSm
                                color: AppTheme.textTertiary
                                visible: !projectHover.hovered
                            }
                            RowLayout {
                                visible: projectHover.hovered
                                spacing: AppTheme.spacingXs
                                CompactButton {
                                    iconName: "package"
                                    MouseArea {
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {}
                                    }
                                }
                                CompactButton {
                                    iconName: "delete"
                                    MouseArea {
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {}
                                    }
                                }
                            }

                        }
                    }
                }
                Text {
                    visible: projectList.count === 0 && root.catalog.loadError === ""
                    text: qsTr("还没有作品")
                    color: AppTheme.textSecondary
                    font.pixelSize: AppTheme.fontSizeBody
                    Layout.alignment: Qt.AlignHCenter
                }
                RowLayout {
                    visible: root.catalog.loadError !== ""
                    Layout.fillWidth: true
                    Text {
                        Layout.fillWidth: true
                        text: root.catalog.loadError
                        color: AppTheme.errorColor
                        font.pixelSize: AppTheme.fontSizeBody
                        wrapMode: Text.Wrap
                    }
                    DK.Button {
                        text: qsTr("重试")
                        onClicked: root.catalog.reload()
                    }
                }
            }
        }

        IdeasPage {
            objectName: "welcomeIdeasPage"
            embedded: true
            visible: root.viewIndex === 1
            Layout.fillWidth: true
            Layout.fillHeight: true
        }
    }
}
