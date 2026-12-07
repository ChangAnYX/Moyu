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
        spacing: 20

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 8
            Text {
                text: qsTr("墨语")
                color: AppTheme.text
                font.pixelSize: 32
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
                color: AppTheme.dangerText
                wrapMode: Text.Wrap
            }
            DK.Button { text: qsTr("重试"); onClicked: root.catalog.reload() }
        }

        RowLayout {
            visible: root.viewIndex === 0
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 48

            ColumnLayout {
                Layout.preferredWidth: 250
                Layout.maximumWidth: 250
                Layout.alignment: Qt.AlignTop
                spacing: 10
                Text {
                    text: qsTr("开始")
                    color: AppTheme.text
                    font.pixelSize: 15
                    font.bold: true
                    Layout.bottomMargin: 8
                }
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
                spacing: 10
                RowLayout {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 34
                    Text {
                        text: qsTr("作品")
                        color: AppTheme.text
                        font.pixelSize: 15
                        font.bold: true
                        Layout.fillWidth: true
                    }
                    Text {
                        text: projectList.count + qsTr(" 部")
                        color: AppTheme.dim
                        font.pixelSize: 11
                    }
                }
                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 1
                    color: AppTheme.border
                }
                ListView {
                    id: projectList
                    objectName: "welcomeProjectList"
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    model: root.catalog.projects()
                    clip: true
                    spacing: 4
                    delegate: Rectangle {
                        id: projectRow
                        objectName: "welcomeProjectRow-" + itemId
                        required property string itemId
                        required property string title
                        required property string subtitle
                        width: projectList.width
                        height: 66
                        radius: 5
                        color: projectMouse.containsMouse ? AppTheme.panelHover : "transparent"

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 12
                            anchors.rightMargin: 12
                            spacing: 12
                            DK.Icon {
                                name: "document"
                                size: 18
                                color: AppTheme.blue
                            }
                            ColumnLayout {
                                Layout.fillWidth: true
                                Layout.minimumWidth: 0
                                spacing: 4
                                Text {
                                    Layout.fillWidth: true
                                    text: projectRow.title
                                    color: AppTheme.text
                                    font.pixelSize: 13
                                    font.bold: true
                                    elide: Text.ElideRight
                                }
                                Text {
                                    Layout.fillWidth: true
                                    text: projectRow.subtitle.length > 0 ? projectRow.subtitle : qsTr("未设置类型")
                                    color: AppTheme.muted
                                    font.pixelSize: 11
                                    elide: Text.ElideRight
                                }
                            }
                            DK.Icon {
                                name: "chevronRight"
                                size: 15
                                color: AppTheme.dim
                            }
                        }
                        MouseArea {
                            id: projectMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.projectOpened(projectRow.itemId)
                        }
                    }
                }
                Text {
                    visible: projectList.count === 0 && root.catalog.loadError === ""
                    text: qsTr("还没有作品")
                    color: AppTheme.muted
                    font.pixelSize: 12
                    Layout.alignment: Qt.AlignHCenter
                }
                RowLayout {
                    visible: root.catalog.loadError !== ""
                    Layout.fillWidth: true
                    Text {
                        Layout.fillWidth: true
                        text: root.catalog.loadError
                        color: AppTheme.dangerText
                        font.pixelSize: 12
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
