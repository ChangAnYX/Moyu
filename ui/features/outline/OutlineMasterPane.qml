pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Moyu
import Moyu.Design

QPanel {
    id: root
    Layout.fillWidth: true
    Layout.fillHeight: true
    QScrollView {
        id: fullScroll
        anchors.fill: parent
        anchors.margins: Appearance.panelPadding
        clip: true
        contentWidth: availableWidth
        ColumnLayout {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            spacing: Appearance.sectionSpacing
            QField {
                Layout.fillWidth: true
                label: "全文大纲 · 故事主线"
                value: AppController.masterOutline
                multiline: true
                fieldHeight: 140
                onEdited: (text) => AppController.masterOutline = text
            }
            Text {
                text: "全文大纲定义故事整体方向；具体写作拆解放到卷与章节。"
                color: Appearance.dim
                font.pixelSize: 10
            }
            RowLayout {
                Layout.fillWidth: true
                Layout.topMargin: 5
                ColumnLayout {
                    spacing: 2
                    Text {
                        text: "卷结构"
                        color: Appearance.text
                        font.pixelSize: 13
                        font.bold: true
                    }
                    Text {
                        text: "每卷承接主线中的一个阶段"
                        color: Appearance.dim
                        font.pixelSize: 10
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
            }
            Repeater {
                model: AppController.volumes()
                delegate: Rectangle {
                    id: volumeCard
                    required property string itemId
                    required property string title
                    required property string body
                    required property int index
                    Layout.fillWidth: true
                    Layout.preferredHeight: 163
                    radius: Appearance.radius
                    color: Appearance.panelRaised
                    border.color: Appearance.borderStrong
                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 14
                        spacing: 9
                        RowLayout {
                            Layout.fillWidth: true
                            Rectangle {
                                Layout.preferredWidth: 29
                                Layout.preferredHeight: 29
                                radius: Appearance.controlRadius
                                color: Appearance.selection
                                Text {
                                    anchors.centerIn: parent
                                    text: String(volumeCard.index + 1).padStart(2, "0")
                                    color: Appearance.accentText
                                    font.pixelSize: 11
                                    font.bold: true
                                }
                            }
                            Text {
                                text: volumeCard.title
                                color: Appearance.text
                                font.pixelSize: 13
                                font.bold: true
                                Layout.fillWidth: true
                            }
                            QButton {
                                text: "移除"
                                compact: true
                                onClicked: AppController.requestConfirm("remove-volume", volumeCard.itemId)
                            }
                        }
                        QTextArea {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 65
                            text: volumeCard.body
                            color: Appearance.text
                            font.pixelSize: 11
                            wrapMode: TextEdit.Wrap
                            selectByMouse: true
                            onTextChanged: if (activeFocus)
                                AppController.updateVolumeField(volumeCard.itemId, "body", text)
                            background: Rectangle {
                                radius: Appearance.controlRadius
                                color: Appearance.sidebar
                                border.color: Appearance.borderStrong
                            }
                        }
                        Text {
                            text: "章节大纲 · 章节号全书连续"
                            color: Appearance.dim
                            font.pixelSize: 10
                        }
                    }
                }
            }
        }
    }
}
