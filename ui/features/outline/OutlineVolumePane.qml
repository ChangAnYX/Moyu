pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Moyu
import Moyu.Design

QPanel {
    id: root
    property string selectedVolumeId: ""
    property var selectedVolume: ({})
    signal selectedVolumeRequested(string id)
    signal volumeUpdated
    signal chapterEditRequested
    Layout.fillWidth: true
    Layout.fillHeight: true
    QScrollView {
        id: volumeScroll
        anchors.fill: parent
        anchors.margins: Appearance.panelPadding
        clip: true
        contentWidth: availableWidth
        ColumnLayout {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            spacing: Appearance.sectionSpacing
            RowLayout {
                Layout.fillWidth: true
                spacing: 5
                Repeater {
                    model: AppController.volumes()
                    delegate: QButton {
                        required property string itemId
                        required property string title
                        text: title
                        compact: true
                        primary: itemId === root.selectedVolumeId
                        onClicked: root.selectedVolumeRequested(itemId)
                    }
                }
                Item {
                    Layout.fillWidth: true
                }
                QButton {
                    text: "+ 新增卷"
                    compact: true
                    onClicked: AppController.requestForm("volume", "")
                }
                QButton {
                    text: "移除本卷"
                    compact: true
                    onClicked: AppController.requestConfirm("remove-volume", root.selectedVolumeId)
                }
            }
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 296
                radius: Appearance.radius
                color: Appearance.panelRaised
                border.color: Appearance.borderStrong
                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 15
                    spacing: 12
                    QField {
                        Layout.fillWidth: true
                        label: "卷名"
                        value: root.selectedVolume.title || ""
                        onEdited: (text) => {
                            AppController.updateVolumeField(root.selectedVolumeId, "title", text);
                            root.volumeUpdated();
                        }
                    }
                    QField {
                        Layout.fillWidth: true
                        label: "卷大纲"
                        value: root.selectedVolume.body || ""
                        multiline: true
                        fieldHeight: 140
                        onEdited: (text) => AppController.updateVolumeField(root.selectedVolumeId, "body", text)
                    }
                    Text {
                        text: "章节可在章节大纲页调整；章节号全书连续。"
                        color: Appearance.dim
                        font.pixelSize: 10
                    }
                }
            }
            RowLayout {
                Layout.fillWidth: true
                ColumnLayout {
                    spacing: 2
                    Text {
                        text: "本卷章节"
                        color: Appearance.text
                        font.pixelSize: 13
                        font.bold: true
                    }
                    Text {
                        text: "章节正文由章节大纲生成并绑定"
                        color: Appearance.dim
                        font.pixelSize: 10
                    }
                }
                Item {
                    Layout.fillWidth: true
                }
                QButton {
                    text: "+ 新建章节大纲"
                    compact: true
                    primary: true
                    onClicked: AppController.requestForm("chapter", root.selectedVolumeId)
                }
            }
            Repeater {
                model: AppController.chapters()
                delegate: Rectangle {
                    id: chapterCard
                    required property string itemId
                    required property string title
                    required property string volume
                    required property int number
                    required property var record
                    visible: volume === root.selectedVolume.title
                    Layout.fillWidth: true
                    Layout.preferredHeight: visible ? 58 : 0
                    radius: Appearance.controlRadius
                    color: Appearance.panelRaised
                    border.color: Appearance.borderStrong
                    RowLayout {
                        anchors.fill: parent
                        anchors.margins: 9
                        spacing: 12
                        Text {
                            text: String(chapterCard.number).padStart(2, "0")
                            color: Appearance.blue
                            font.pixelSize: 11
                            font.bold: true
                        }
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 2
                            Text {
                                text: chapterCard.title
                                color: Appearance.text
                                font.pixelSize: 12
                                font.bold: true
                            }
                            Text {
                                text: chapterCard.record.summary || "补充章节内容与节拍"
                                color: Appearance.dim
                                font.pixelSize: 10
                                elide: Text.ElideRight
                                Layout.fillWidth: true
                            }
                        }
                        QButton {
                            text: "编辑"
                            compact: true
                            onClicked: {
                                AppController.selectedChapterId = chapterCard.itemId;
                                root.chapterEditRequested();
                            }
                        }
                    }
                }
            }
        }
    }
}
