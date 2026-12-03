import QtQuick
import QtQuick.Controls as QQC
import QtQuick.Layouts
import QtQuick.Window
import MoyuApp
import DesignKit as DK

Rectangle {
    id: root
    objectName: "statusBar"
    implicitHeight: 30
    color: AppTheme.topbar
    property int unreadCount: 0
    readonly property int messageCount: notifications.count

    function recordMessage(message) {
        notifications.insert(0, {
            body: message,
            time: Qt.formatTime(new Date(), "hh:mm")
        });
        if (notifications.count > 100)
            notifications.remove(100);
        if (!messagesPopup.visible)
            unreadCount++;
    }

    component StatusAction: DK.IconButton {
        id: action
        implicitWidth: 30
        implicitHeight: 29
        iconSize: 15
        background: Rectangle {
            radius: 0
            color: action.down || action.hovered ? AppTheme.panelHover
                 : action.selected ? AppTheme.blueWash : "transparent"
        }
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 0
        anchors.rightMargin: 0
        spacing: 3

        StatusAction {
            objectName: "statusToggleRail"
            iconName: "dockLeft"
            hint: AppController.railVisible ? "收起侧边栏" : "展开侧边栏"
            selected: AppController.railVisible
            onClicked: WorkspaceCommands.executeCommand("layout.sidebar")
        }
        Text {
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            text: AppController.projectTitle + "  ·  " + AppController.moduleTitle
            color: AppTheme.muted
            font.pixelSize: 11
            elide: Text.ElideRight
            verticalAlignment: Text.AlignVCenter
        }
        StatusAction {
            objectName: "statusToggleAi"
            iconName: "dockRight"
            hint: AppController.aiVisible ? "收起 AI 协作台" : "展开 AI 协作台"
            selected: AppController.aiVisible
            onClicked: WorkspaceCommands.executeCommand("layout.ai")
        }
        StatusAction {
            id: messageButton
            objectName: "statusMessagesButton"
            iconName: "ringer"
            hint: "消息"
            selected: messagesPopup.visible
            onClicked: messagesPopup.visible ? messagesPopup.close() : messagesPopup.open()

            Rectangle {
                anchors.right: parent.right
                anchors.rightMargin: 3
                anchors.top: parent.top
                anchors.topMargin: 3
                width: 6
                height: 6
                radius: 3
                color: AppTheme.mint
                visible: root.unreadCount > 0
            }
        }
    }

    ListModel { id: notifications }

    Connections {
        target: AppController
        function onToastRequested(message: string): void { root.recordMessage(message) }
    }

    QQC.Popup {
        id: messagesPopup
        objectName: "statusMessagesPopup"
        parent: root
        x: Math.max(8, root.width - width - 8)
        y: -height - 6
        width: Math.min(360, root.width - 16)
        height: Math.min(340, root.Window.window ? root.Window.window.height - 100 : 340)
        padding: 0
        closePolicy: QQC.Popup.CloseOnEscape | QQC.Popup.CloseOnPressOutside
        onOpened: root.unreadCount = 0
        background: Rectangle {
            color: AppTheme.panelRaised
            border.color: AppTheme.borderStrong
            radius: 6
        }

        contentItem: ColumnLayout {
            spacing: 0
            RowLayout {
                Layout.fillWidth: true
                Layout.preferredHeight: 43
                Layout.leftMargin: 12
                Layout.rightMargin: 5
                spacing: 4
                Text {
                    text: qsTr("消息")
                    color: AppTheme.text
                    font.pixelSize: 13
                    font.bold: true
                }
                Text {
                    text: root.messageCount > 0 ? String(root.messageCount) : ""
                    color: AppTheme.dim
                    font.pixelSize: 11
                }
                Item { Layout.fillWidth: true }
                StatusAction {
                    objectName: "statusClearMessages"
                    iconName: "delete"
                    hint: "清空消息"
                    enabled: root.messageCount > 0
                    onClicked: {
                        notifications.clear();
                        root.unreadCount = 0;
                    }
                }
                StatusAction {
                    iconName: "chromeClose"
                    hint: "关闭消息"
                    onClicked: messagesPopup.close()
                }
            }
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 1
                color: AppTheme.border
            }
            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true

                ListView {
                    id: messageList
                    objectName: "statusMessageList"
                    anchors.fill: parent
                    clip: true
                    model: notifications
                    delegate: Item {
                        required property string body
                        required property string time
                        width: messageList.width
                        height: Math.max(58, messageText.paintedHeight + 30)
                        Text {
                            id: messageText
                            anchors.left: parent.left
                            anchors.right: timeLabel.left
                            anchors.leftMargin: 13
                            anchors.rightMargin: 9
                            anchors.verticalCenter: parent.verticalCenter
                            text: body
                            color: AppTheme.text
                            font.pixelSize: 11
                            wrapMode: Text.Wrap
                            maximumLineCount: 3
                            elide: Text.ElideRight
                        }
                        Text {
                            id: timeLabel
                            anchors.right: parent.right
                            anchors.rightMargin: 13
                            anchors.top: parent.top
                            anchors.topMargin: 18
                            text: time
                            color: AppTheme.dim
                            font.pixelSize: 10
                        }
                        Rectangle {
                            anchors.bottom: parent.bottom
                            anchors.left: parent.left
                            anchors.right: parent.right
                            height: 1
                            color: AppTheme.border
                        }
                    }
                    QQC.ScrollBar.vertical: QQC.ScrollBar { policy: QQC.ScrollBar.AsNeeded }
                }
                Text {
                    objectName: "statusMessagesEmpty"
                    anchors.centerIn: parent
                    visible: root.messageCount === 0
                    text: qsTr("暂无消息")
                    color: AppTheme.muted
                    font.pixelSize: 12
                }
            }
        }
    }
}
