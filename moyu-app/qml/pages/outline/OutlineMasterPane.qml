pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import MoyuApp
import DesignKit as DK

Panel {
    id: root
    required property var pageModel
    Layout.fillWidth: true
    Layout.fillHeight: true
    DK.ScrollView {
        id: fullScroll
        scrollBarEdgeItem: root
        anchors.fill: parent
        anchors.margins: AppTheme.spacingLg
        clip: true
        contentWidth: availableWidth
        ColumnLayout {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            spacing: AppTheme.spacingMd
            FieldMultiLine {
                Layout.fillWidth: true
                label: "全文大纲 · 故事主线"
                value: root.pageModel.masterOutline
                fieldHeight: 140
                onEdited: (text) => root.pageModel.setProjectField("master_outline", text)
            }
            Text {
                text: qsTr("全文大纲定义故事整体方向；具体写作拆解放到卷与章节。")
                color: AppTheme.textTertiary
                font.pixelSize: AppTheme.fontSizeCaption
            }
            RowLayout {
                Layout.fillWidth: true
                Layout.topMargin: 5
                ColumnLayout {
                    spacing: 2
                    Text {
                        text: qsTr("卷结构")
                        color: AppTheme.textPrimary
                        font.pixelSize: AppTheme.fontSizeTitle4
                        font.bold: true
                    }
                    Text {
                        text: qsTr("每卷承接主线中的一个阶段")
                        color: AppTheme.textTertiary
                        font.pixelSize: AppTheme.fontSizeCaption
                    }
                }
                Item {
                    Layout.fillWidth: true
                }
                CompactButton {
                    primary: true
                    iconName: "add"
                    text: qsTr("新增卷")
                    onClicked: UiState.requestForm("volume", "")
                }
            }
            Repeater {
                model: root.pageModel.volumes()
                delegate: Panel {
                    id: volumeCard
                    required property string itemId
                    required property string title
                    required property string body
                    required property int index
                    Layout.fillWidth: true
                    Layout.preferredHeight: 163
                    color: AppTheme.surfaceContainer
                    border.color: AppTheme.outline
                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 14
                        spacing: 9
                        RowLayout {
                            Layout.fillWidth: true
                            Rectangle {
                                Layout.preferredWidth: 29
                                Layout.preferredHeight: 29
                                radius: AppTheme.panelRadius
                                color: AppTheme.accentContainer
                                Text {
                                    anchors.centerIn: parent
                                    text: String(volumeCard.index + 1).padStart(2, "0")
                                    color: AppTheme.accent
                                    font.pixelSize: AppTheme.fontSizeBodySmall
                                    font.bold: true
                                }
                            }
                            Text {
                                text: volumeCard.title
                                color: AppTheme.textPrimary
                                font.pixelSize: AppTheme.fontSizeTitle4
                                font.bold: true
                                Layout.fillWidth: true
                            }
                            CompactButton {
                                text: qsTr("移除")
                                onClicked: UiState.requestConfirm("remove-volume", volumeCard.itemId)
                            }
                        }
                        DK.TextArea {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 65
                            text: volumeCard.body
                            color: AppTheme.textPrimary
                            font.pixelSize: AppTheme.fontSizeBodySmall
                            wrapMode: TextEdit.Wrap
                            selectByMouse: true
                            onTextChanged: if (activeFocus)
                                root.pageModel.updateVolumeField(volumeCard.itemId, "body", text)
                            background: Rectangle {
                                radius: AppTheme.panelRadius
                                color: AppTheme.surfaceContainerLowest
                                border.color: AppTheme.outline
                            }
                        }
                        Text {
                            text: qsTr("章节大纲 · 章节号全书连续")
                            color: AppTheme.textTertiary
                            font.pixelSize: AppTheme.fontSizeCaption
                        }
                    }
                }
            }
        }
    }
}

