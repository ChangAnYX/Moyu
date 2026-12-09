import QtQuick
import QtQuick.Controls as QQC
import QtQuick.Layouts
import QtQuick.Window
import MoyuApp
import DesignKit as DK

Rectangle {
    id: root
    required property var catalog
    objectName: "statusBar"
    implicitHeight: 30
    color: AppTheme.surfaceContainerLowest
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
        iconSize: AppTheme.iconSizeSm
        background: Rectangle {
            radius: AppTheme.radiusNone
            color: action.down || action.hovered ? AppTheme.surfaceContainerHighest
                 : action.selected ? AppTheme.accentContainer : AppTheme.transparent
        }
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: AppTheme.spacingNone
        anchors.rightMargin: AppTheme.spacingNone
        spacing: AppTheme.spacingXs

        StatusAction {
            objectName: "statusToggleRail"
            iconName: "dockLeft"
            hint: UiState.railVisible ? "收起侧边栏" : "展开侧边栏"
            selected: UiState.railVisible
            onClicked: UiCommands.executeCommand("layout.sidebar")
        }
        Text {
            Layout.fillWidth: true
            Layout.minimumWidth: AppTheme.spacingNone
            text: root.catalog.projectTitle + "  ·  " + UiState.moduleTitle
            color: AppTheme.textSecondary
            font.pixelSize: AppTheme.fontSizeBodySmall
            elide: Text.ElideRight
            verticalAlignment: Text.AlignVCenter
        }
        StatusAction {
            objectName: "statusToggleAi"
            iconName: "dockRight"
            hint: UiState.aiVisible ? "收起 AI 协作台" : "展开 AI 协作台"
            selected: UiState.aiVisible
            onClicked: UiCommands.executeCommand("layout.ai")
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
                anchors.rightMargin: AppTheme.spacingXs
                anchors.top: parent.top
                anchors.topMargin: AppTheme.spacingXs
                width: AppTheme.spacingXs
                height: AppTheme.spacingXs
                radius: AppTheme.radiusSm
                color: AppTheme.success
                visible: root.unreadCount > 0
            }
        }
    }

    ListModel { id: notifications }

    Connections {
        target: UiState
        function onToastRequested(message: string): void { root.recordMessage(message) }
    }

    QQC.Popup {
        id: messagesPopup
        objectName: "statusMessagesPopup"
        parent: root
        x: Math.max(AppTheme.spacingSm, root.width - width - AppTheme.spacingSm)
        y: -height - AppTheme.spacingSm
        width: Math.min(360, root.width - AppTheme.spacingLg)
        height: Math.min(340, root.Window.window ? root.Window.window.height - 100 : 340)
        padding: AppTheme.spacingNone
        closePolicy: QQC.Popup.CloseOnEscape | QQC.Popup.CloseOnPressOutside
        onOpened: root.unreadCount = 0
        background: Rectangle {
            color: AppTheme.surfaceContainerHigh
            border.color: AppTheme.outline
            radius: AppTheme.controlRadius
        }

        contentItem: ColumnLayout {
            spacing: AppTheme.spacingNone
            RowLayout {
                Layout.fillWidth: true
                Layout.preferredHeight: 43
                Layout.leftMargin: AppTheme.spacingMd
                Layout.rightMargin: AppTheme.spacingSm
                spacing: AppTheme.spacingXs
                Text {
                    text: qsTr("消息")
                    color: AppTheme.textPrimary
                    font.pixelSize: AppTheme.fontSizeTitle4
                    font.bold: true
                }
                Text {
                    text: root.messageCount > 0 ? String(root.messageCount) : ""
                    color: AppTheme.textTertiary
                    font.pixelSize: AppTheme.fontSizeBodySmall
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
                Layout.preferredHeight: AppTheme.dividerWidth
                color: AppTheme.outlineVariant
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
                            anchors.leftMargin: AppTheme.spacingMd
                            anchors.rightMargin: AppTheme.spacingSm
                            anchors.verticalCenter: parent.verticalCenter
                            text: body
                            color: AppTheme.textPrimary
                            font.pixelSize: AppTheme.fontSizeBodySmall
                            wrapMode: Text.Wrap
                            maximumLineCount: 3
                            elide: Text.ElideRight
                        }
                        Text {
                            id: timeLabel
                            anchors.right: parent.right
                            anchors.rightMargin: AppTheme.spacingMd
                            anchors.top: parent.top
                            anchors.topMargin: AppTheme.spacingLg
                            text: time
                            color: AppTheme.textTertiary
                            font.pixelSize: AppTheme.fontSizeCaption
                        }
                        Rectangle {
                            anchors.bottom: parent.bottom
                            anchors.left: parent.left
                            anchors.right: parent.right
                            height: AppTheme.dividerWidth
                            color: AppTheme.outlineVariant
                        }
                    }
                    QQC.ScrollBar.vertical: QQC.ScrollBar { policy: QQC.ScrollBar.AsNeeded }
                }
                Text {
                    objectName: "statusMessagesEmpty"
                    anchors.centerIn: parent
                    visible: root.messageCount === 0
                    text: qsTr("暂无消息")
                    color: AppTheme.textSecondary
                    font.pixelSize: AppTheme.fontSizeBody
                }
            }
        }
    }
}
