pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import MoyuApp
import DesignKit as DK

Panel {
    id: root
    required property var pageModel
    property string selectedVolumeId: ""
    property var selectedVolume: ({})
    signal selectedVolumeRequested(string id)
    signal volumeUpdated
    signal chapterEditRequested
    Layout.fillWidth: true
    Layout.fillHeight: true

    DK.ScrollView {
        id: volumeScroll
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
            RowLayout {
                Layout.fillWidth: true
                spacing: 5
                Repeater {
                    model: root.pageModel.volumes()
                    delegate: CompactButton {
                        required property string itemId
                        required property string title
                        text: title
                        primary: itemId === root.selectedVolumeId
                        onClicked: root.selectedVolumeRequested(itemId)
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
                CompactButton {
                    text: qsTr("移除本卷")
                    onClicked: UiState.requestConfirm("remove-volume", root.selectedVolumeId)
                }
            }
            Panel {
                Layout.fillWidth: true
                Layout.preferredHeight: 296
                color: AppTheme.surfaceContainer
                border.color: AppTheme.outline
                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 15
                    spacing: AppTheme.spacingMd
                    FieldSingleLine {
                        Layout.fillWidth: true
                        label: "卷名"
                        value: root.selectedVolume.title || ""
                        onEdited: (text) => {
                            root.pageModel.updateVolumeField(root.selectedVolumeId, "title", text);
                            root.volumeUpdated();
                        }
                    }
                    FieldMultiLine {
                        Layout.fillWidth: true
                        label: "卷大纲"
                        value: root.selectedVolume.body || ""
                        fieldHeight: 140
                        onEdited: (text) => root.pageModel.updateVolumeField(root.selectedVolumeId, "body", text)
                    }
                    Text {
                        text: qsTr("章节可在章节大纲页调整；章节号全书连续。")
                        color: AppTheme.textTertiary
                        font.pixelSize: AppTheme.fontSizeCaption
                    }
                }
            }
            RowLayout {
                Layout.fillWidth: true
                ColumnLayout {
                    spacing: 2
                    Text {
                        text: qsTr("本卷章节")
                        color: AppTheme.textPrimary
                        font.pixelSize: AppTheme.fontSizeTitle4
                        font.bold: true
                    }
                    Text {
                        text: qsTr("章节正文由章节大纲生成并绑定")
                        color: AppTheme.textTertiary
                        font.pixelSize: AppTheme.fontSizeCaption
                    }
                }
                Item {
                    Layout.fillWidth: true
                }
                CompactButton {
                    iconName: "add"
                    text: qsTr("新建章节大纲")
                    primary: true
                    onClicked: UiState.requestForm("chapter", root.selectedVolumeId)
                }
            }
            Repeater {
                model: root.pageModel.chapters()
                delegate: Panel {
                    id: chapterCard
                    required property string itemId
                    required property string title
                    required property string volume
                    required property int number
                    required property var record
                    visible: volume === root.selectedVolume.title
                    Layout.fillWidth: true
                    Layout.preferredHeight: visible ? 58 : 0
                    color: AppTheme.surfaceContainer
                    border.color: AppTheme.outline
                    RowLayout {
                        anchors.fill: parent
                        anchors.margins: 9
                        spacing: AppTheme.spacingMd
                        Text {
                            text: String(chapterCard.number).padStart(2, "0")
                            color: AppTheme.accent
                            font.pixelSize: AppTheme.fontSizeBodySmall
                            font.bold: true
                        }
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 2
                            Text {
                                text: chapterCard.title
                                color: AppTheme.textPrimary
                                font.pixelSize: AppTheme.fontSizeBody
                                font.bold: true
                            }
                            Text {
                                text: chapterCard.record.summary || "补充章节内容与节拍"
                                color: AppTheme.textTertiary
                                font.pixelSize: AppTheme.fontSizeCaption
                                elide: Text.ElideRight
                                Layout.fillWidth: true
                            }
                        }
                        CompactButton {
                            text: qsTr("编辑")
                            onClicked: {
                                UiState.selectedChapterId = chapterCard.itemId;
                                root.chapterEditRequested();
                            }
                        }
                    }
                }
            }
        }
    }
}

