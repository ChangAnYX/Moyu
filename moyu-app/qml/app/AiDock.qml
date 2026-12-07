import QtQuick
import QtQuick.Layouts
import MoyuApp
import DesignKit as DK
import "../presentation/WorkspaceProjection.js" as Projection

Rectangle {
    id: root
    property string promptText: ""
    property string candidate: ""
    readonly property var currentObject: Projection.currentObjectReference({
        module: UiState.module, outlineTier: UiState.outlineTier,
        volumeId: UiState.outlineVolumeId, chapterId: UiState.selectedChapterId,
        settingTab: UiState.settingTab, loreId: UiState.settingLoreId,
        characterId: UiState.selectedCharacterId }, {
        project: UiState.project.currentProjectRecord,
        volumes: UiState.writing.volumeRows, chapters: UiState.writing.chapterRows,
        personas: UiState.story.personaRows, lore: UiState.story.loreRows })
    readonly property int referenceWordCount: Projection.referenceWordCount(
        UiState.project.projectRules,
        Projection.referenceCatalog(UiState.project.currentProjectRecord,
            UiState.writing.volumeRows, UiState.writing.chapterRows,
            UiState.writing.sceneRows, UiState.story.personaRows,
            UiState.story.loreRows), UiState.aiReferenceIds)

    function generateCandidate() {
        UiState.notifyUser(qsTr("尚未接入 AI 生成服务"))
    }

    function applyCandidate(text) {
        if (!candidate || !UiState.selectedChapterId || !String(text || "").trim())
            return false
        const body = UiState.writing.chapterBody
            + (UiState.writing.chapterBody ? "\n\n" : "") + String(text).trim()
        if (!UiState.writing.updateChapterBody(body)) return false
        candidate = ""
        return true
    }

    Connections {
        target: UiState
        function onCurrentProjectIdChanged() { root.candidate = "" }
        function onSelectedChapterIdChanged() { root.candidate = "" }
    }
    color: AppTheme.sidebar
    border.width: 0
    Rectangle {
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        width: 1
        color: AppTheme.border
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
                        color: AppTheme.blue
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
                    color: AppTheme.text
                    font.pixelSize: 13
                    font.bold: true
                }
                Text {
                    text: qsTr("仅在你触发后生成，不会自动建议")
                    color: AppTheme.muted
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
                    color: AppTheme.dim
                    font.pixelSize: 9
                    font.letterSpacing: 1
                }
                Text {
                    text: root.currentObject.title
                    color: AppTheme.text
                    font.pixelSize: 13
                    font.bold: true
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                }
                Text {
                    text: qsTr("项目规则固定包含 · 参考资料可选")
                    color: AppTheme.dim
                    font.pixelSize: 9
                    wrapMode: Text.Wrap
                }
            }
        }
        RowLayout {
            Layout.fillWidth: true
            Text {
                text: qsTr("参考资料")
                color: AppTheme.text
                font.pixelSize: 11
                font.bold: true
            }
            Item {
                Layout.fillWidth: true
            }
            Text {
                text: qsTr("当前对象固定包含")
                color: AppTheme.dim
                font.pixelSize: 9
            }
        }
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 44
            radius: 8
            color: AppTheme.inputBackground
            border.color: AppTheme.border
            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 10
                anchors.rightMargin: 8
                Text {
                    text: UiState.aiReferenceIds.length
                        ? qsTr("已选 %1 项 · 约 %2 字").arg(UiState.aiReferenceIds.length)
                            .arg(root.referenceWordCount)
                        : qsTr("未选择参考资料")
                    color: AppTheme.muted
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
        CompactButton {
            objectName: "aiReferencePicker"
            iconName: "add"
            text: qsTr("选择参考资料")
            Layout.fillWidth: true
            onClicked: UiState.requestReferenceDialog()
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
            onClicked: root.generateCandidate()
        }
        Text {
            text: qsTr("候选结果 · 可编辑")
            color: AppTheme.text
            font.pixelSize: 11
            font.bold: true
        }
        DK.TextArea {
            id: candidateView
            Layout.fillWidth: true
            Layout.fillHeight: true
            text: root.candidate
            color: AppTheme.muted
            font.pixelSize: 11
            wrapMode: TextEdit.Wrap
            selectByMouse: true
            placeholderText: qsTr("生成结果将在这里显示。不会自动写入。")
            placeholderTextColor: AppTheme.dim
            background: Rectangle {
                radius: 8
                color: AppTheme.inputBackground
                border.color: AppTheme.border
            }
        }
        RowLayout {
            Layout.fillWidth: true
            CompactButton {
                text: qsTr("复制")
                enabled: candidateView.text.length > 0
                onClicked: {
                    candidateView.selectAll();
                    candidateView.copy();
                    candidateView.deselect();
                    UiState.notifyUser("候选已复制");
                }
            }
            Item {
                Layout.fillWidth: true
            }
            CompactButton {
                visible: UiState.module === "chapter"
                text: qsTr("确认追加到正文")
                primary: true
                enabled: root.candidate.length > 0
                         && candidateView.text.trim().length > 0
                onClicked: root.applyCandidate(candidateView.text)
            }
        }
        Text {
            text: qsTr("模拟内容仅供交互验证；未接入真实 AI 服务。")
            color: AppTheme.dim
            font.pixelSize: 9
            wrapMode: Text.Wrap
            Layout.fillWidth: true
            Layout.rightMargin: 82
        }
    }
}

