pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import MoyuApp
import DesignKit as DK

Panel {
    id: root
    Layout.fillWidth: true
    Layout.fillHeight: true
    DK.ScrollView {
        id: fullScroll
        scrollBarEdgeItem: root
        anchors.fill: parent
        anchors.margins: AppTheme.panelPadding
        clip: true
        contentWidth: availableWidth
        ColumnLayout {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            spacing: AppTheme.sectionSpacing
            FieldMultiLine {
                Layout.fillWidth: true
                label: "全文大纲 · 故事主线"
                value: AppController.masterOutline
                fieldHeight: 140
                onEdited: (text) => AppController.masterOutline = text
            }
            Text {
                text: qsTr("全文大纲定义故事整体方向；具体写作拆解放到卷与章节。")
                color: DK.Theme.dim
                font.pixelSize: 10
            }
            RowLayout {
                Layout.fillWidth: true
                Layout.topMargin: 5
                ColumnLayout {
                    spacing: 2
                    Text {
                        text: qsTr("卷结构")
                        color: DK.Theme.text
                        font.pixelSize: 13
                        font.bold: true
                    }
                    Text {
                        text: qsTr("每卷承接主线中的一个阶段")
                        color: DK.Theme.dim
                        font.pixelSize: 10
                    }
                }
                Item {
                    Layout.fillWidth: true
                }
                DK.Button {
                    iconName: "add"
                    text: qsTr("新增卷")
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
                    radius: AppTheme.cornerRadius
                    color: DK.Theme.panelRaised
                    border.color: DK.Theme.borderStrong
                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 14
                        spacing: 9
                        RowLayout {
                            Layout.fillWidth: true
                            Rectangle {
                                Layout.preferredWidth: 29
                                Layout.preferredHeight: 29
                                radius: AppTheme.cornerRadius
                                color: AppTheme.selection
                                Text {
                                    anchors.centerIn: parent
                                    text: String(volumeCard.index + 1).padStart(2, "0")
                                    color: DK.Theme.blue
                                    font.pixelSize: 11
                                    font.bold: true
                                }
                            }
                            Text {
                                text: volumeCard.title
                                color: DK.Theme.text
                                font.pixelSize: 13
                                font.bold: true
                                Layout.fillWidth: true
                            }
                            DK.Button {
                                text: qsTr("移除")
                                compact: true
                                onClicked: AppController.requestConfirm("remove-volume", volumeCard.itemId)
                            }
                        }
                        DK.TextArea {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 65
                            text: volumeCard.body
                            color: DK.Theme.text
                            font.pixelSize: 11
                            wrapMode: TextEdit.Wrap
                            selectByMouse: true
                            onTextChanged: if (activeFocus)
                                AppController.updateVolumeField(volumeCard.itemId, "body", text)
                            background: Rectangle {
                                radius: AppTheme.cornerRadius
                                color: DK.Theme.sidebar
                                border.color: DK.Theme.borderStrong
                            }
                        }
                        Text {
                            text: qsTr("章节大纲 · 章节号全书连续")
                            color: DK.Theme.dim
                            font.pixelSize: 10
                        }
                    }
                }
            }
        }
    }
}

