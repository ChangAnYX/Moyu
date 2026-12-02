import QtQuick
import QtQuick.Controls as QQC
import QtQuick.Layouts
import MoyuApp
import DesignKit as DK

Rectangle {
    id: root
    property string promptText: ""
    color: DK.Theme.sidebar
    border.width: 0
    Rectangle {
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        width: 1
        color: DK.Theme.border
    }
    ColumnLayout {
        anchors.fill: parent
        anchors.leftMargin: 13
        anchors.rightMargin: 13
        anchors.topMargin: 15
        anchors.bottomMargin: 12
        spacing: 10
        RowLayout {
            Layout.fillWidth: true
            Rectangle {
                Layout.preferredWidth: 28
                Layout.preferredHeight: 28
                radius: 9
                gradient: Gradient {
                    GradientStop {
                        position: 0
                        color: AppTheme.violet
                    }
                    GradientStop {
                        position: 1
                        color: DK.Theme.blue
                    }
                }
                DK.Icon {
                    anchors.centerIn: parent
                    name: "lightbulb"
                    color: AppTheme.background
                    size: 14
                }
            }
            ColumnLayout {
                spacing: 2
                Text {
                    text: qsTr("AI 与人一起完善")
                    color: DK.Theme.text
                    font.pixelSize: 13
                    font.bold: true
                }
                Text {
                    text: qsTr("仅在你触发后生成，不会自动建议")
                    color: DK.Theme.muted
                    font.pixelSize: 9
                }
            }
            Item {
                Layout.fillWidth: true
            }
            DK.Icon {
                name: "circleFill"
                color: AppTheme.mint
                size: 8
            }
        }
        Panel {
            Layout.fillWidth: true
            Layout.preferredHeight: 96
            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 11
                spacing: 5
                Text {
                    text: qsTr("当前对象")
                    color: DK.Theme.dim
                    font.pixelSize: 9
                    font.letterSpacing: 1
                }
                Text {
                    text: AppController.aiObjectLabel
                    color: DK.Theme.text
                    font.pixelSize: 13
                    font.bold: true
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                }
                Text {
                    text: qsTr("项目规则固定包含 · 参考资料可选")
                    color: DK.Theme.dim
                    font.pixelSize: 9
                    wrapMode: Text.Wrap
                }
            }
        }
        RowLayout {
            Layout.fillWidth: true
            Text {
                text: qsTr("参考资料")
                color: DK.Theme.text
                font.pixelSize: 11
                font.bold: true
            }
            Item {
                Layout.fillWidth: true
            }
            Text {
                text: qsTr("当前对象固定包含")
                color: DK.Theme.dim
                font.pixelSize: 9
            }
        }
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 44
            radius: 8
            color: DK.Theme.inputBackground
            border.color: DK.Theme.border
            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 10
                anchors.rightMargin: 8
                Text {
                    text: AppController.aiReferenceSummary
                    color: DK.Theme.muted
                    font.pixelSize: 10
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                }
                DK.Icon {
                    name: "accept"
                    color: AppTheme.mint
                    size: 12
                }
            }
        }
        DK.Button {
            objectName: "aiReferencePicker"
            iconName: "add"
            text: qsTr("选择参考资料")
            compact: true
            Layout.fillWidth: true
            onClicked: AppController.requestReferenceDialog()
        }
        FieldMultiLine {
            Layout.fillWidth: true
            Layout.preferredHeight: 145
            label: "给当前对象的指令"
            value: ""
            placeholder: "描述希望完善的内容…"
            fieldHeight: 115
            onEdited: promptText = text
        }
        DK.Button {
            iconName: "lightbulb"
            text: qsTr("生成候选")
            primary: true
            Layout.fillWidth: true
            onClicked: AppController.generateCandidate(root.promptText)
        }
        Text {
            text: qsTr("候选结果 · 可编辑")
            color: DK.Theme.text
            font.pixelSize: 11
            font.bold: true
        }
        DK.TextArea {
            id: candidateView
            Layout.fillWidth: true
            Layout.fillHeight: true
            text: AppController.candidate
            color: DK.Theme.muted
            font.pixelSize: 11
            wrapMode: TextEdit.Wrap
            selectByMouse: true
            placeholderText: qsTr("生成结果将在这里显示。不会自动写入。")
            placeholderTextColor: DK.Theme.dim
            background: Rectangle {
                radius: 8
                color: DK.Theme.inputBackground
                border.color: DK.Theme.border
            }
        }
        RowLayout {
            Layout.fillWidth: true
            DK.Button {
                text: qsTr("复制")
                compact: true
                enabled: candidateView.text.length > 0
                onClicked: {
                    candidateView.selectAll();
                    candidateView.copy();
                    candidateView.deselect();
                    AppController.notifyUser("候选已复制");
                }
            }
            Item {
                Layout.fillWidth: true
            }
            DK.Button {
                visible: AppController.module === "chapter"
                text: qsTr("确认追加到正文")
                compact: true
                primary: true
                enabled: AppController.candidate.length > 0
                         && candidateView.text.trim().length > 0
                onClicked: AppController.applyCandidate(candidateView.text)
            }
        }
        Text {
            text: qsTr("模拟内容仅供交互验证；未接入真实 AI 服务。")
            color: DK.Theme.dim
            font.pixelSize: 9
            wrapMode: Text.Wrap
            Layout.fillWidth: true
            Layout.rightMargin: 82
        }
    }
}

