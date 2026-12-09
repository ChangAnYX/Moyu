import QtQuick
import QtQuick.Layouts
import MoyuApp
import DesignKit as DK
import "../presentation/WorkspaceProjection.js" as Projection
import "../api/Utils.js" as ApiUtils

Rectangle {
    id: root
    property var editorPage: null
    property string promptText: ""
    property string candidate: ""
    property var projectRow: ({})
    property var volumeRows: []
    property var chapterRows: []
    property var sceneRows: []
    property var personaRows: []
    property var loreRows: []
    property string loadError: ""
    property string saveError: ""
    readonly property var currentObject: Projection.currentObjectReference({
        module: UiState.module, outlineTier: UiState.outlineTier,
        volumeId: UiState.outlineVolumeId, chapterId: UiState.selectedChapterId,
        settingTab: UiState.settingTab, loreId: UiState.settingLoreId,
        characterId: UiState.selectedCharacterId }, {
        project: projectRow, volumes: volumeRows, chapters: chapterRows,
        personas: personaRows, lore: loreRows })
    readonly property int referenceWordCount: Projection.referenceWordCount(
        projectRow.ai_rules || "",
        Projection.referenceCatalog(projectRow, volumeRows, chapterRows,
            sceneRows, personaRows, loreRows), UiState.aiReferenceIds)

    function reload() {
        if (!UiState.currentProjectId) return
        const scope = { project_id: UiState.currentProjectId }
        const active = [{ field: "is_archive", op: "eq", value: false }]
        try {
            const project = EntityAPI.get("projects", UiState.currentProjectId)
            const volumes = EntityAPI.listAll("volumes", { scope: scope, filters: active }).rows
            const chapters = EntityAPI.listAll("chapters", { scope: scope, filters: active }).rows
            const scenes = EntityAPI.listAll("scenes", { scope: scope, filters: active }).rows
            const people = EntityAPI.listAll("personas", { scope: scope, filters: active }).rows
            const lore = EntityAPI.listAll("lore_entries", { scope: scope, filters: active }).rows
            projectRow = project
            volumeRows = volumes
            chapterRows = chapters
            sceneRows = scenes
            personaRows = people
            loreRows = lore
            loadError = ""
        } catch (error) { loadError = ApiUtils.userMessage(error, qsTr("加载 AI 参考资料失败")) }
    }
    Component.onCompleted: reload()
    Connections {
        target: DataChanges
        function onChanged(entityKey, scope) {
            if (["projects", "volumes", "chapters", "scenes", "personas", "lore_entries"].includes(entityKey)
                    && (!scope?.project_id || scope.project_id === UiState.currentProjectId))
                root.reload()
        }
    }

    function generateCandidate() {
        UiState.notifyUser(qsTr("尚未接入 AI 生成服务"))
    }

    function applyCandidate(text) {
        if (!candidate || !UiState.selectedChapterId || !String(text || "").trim())
            return false
        if (editorPage && !editorPage.flushPendingEdits()) return false
        try {
            const chapter = EntityAPI.get("chapters", UiState.selectedChapterId,
                { project_id: UiState.currentProjectId })
            const body = (chapter.body || "") + (chapter.body ? "\n\n" : "") + String(text).trim()
            EntityAPI.update("chapters", chapter.id, { body: body },
                { project_id: UiState.currentProjectId })
            saveError = ""
            candidate = ""
            return true
        } catch (error) {
            saveError = ApiUtils.userMessage(error, qsTr("写入候选失败"))
            return false
        }
    }

    Connections {
        target: UiState
        function onCurrentProjectIdChanged() { root.candidate = ""; root.reload() }
        function onSelectedChapterIdChanged() { root.candidate = "" }
    }
    color: AppTheme.surfaceContainerLowest
    border.width: AppTheme.panelBorderWidth
    Rectangle {
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        width: AppTheme.dividerWidth
        color: AppTheme.outlineVariant
    }
    ColumnLayout {
        anchors.fill: parent
        anchors.leftMargin: AppTheme.spacingMd
        anchors.rightMargin: AppTheme.spacingMd
        anchors.topMargin: AppTheme.spacingLg
        anchors.bottomMargin: AppTheme.spacingMd
        spacing: AppTheme.spacingSm
        RowLayout {
            visible: root.loadError !== "" || root.saveError !== ""
            Layout.fillWidth: true
            Text { Layout.fillWidth: true; text: root.saveError || root.loadError;
                color: AppTheme.errorColor; wrapMode: Text.Wrap }
            DK.Button { text: qsTr("重试"); onClicked: root.reload() }
        }
        RowLayout {
            Layout.fillWidth: true
            Rectangle {
                Layout.preferredWidth: 28
                Layout.preferredHeight: 28
                radius: AppTheme.panelRadius
                gradient: Gradient {
                    GradientStop {
                        position: 0
                        color: AppTheme.secondaryAccent
                    }
                    GradientStop {
                        position: 1
                        color: AppTheme.accent
                    }
                }
                DK.Icon {
                    anchors.centerIn: parent
                    name: "lightbulb"
                    color: AppTheme.textOnColor
                    size: AppTheme.iconSizeSm
                }
            }
            ColumnLayout {
                spacing: AppTheme.spacingXs
                Text {
                    text: qsTr("AI 与人一起完善")
                    color: AppTheme.textPrimary
                    font.pixelSize: AppTheme.fontSizeTitle4
                    font.bold: true
                }
                Text {
                    text: qsTr("仅在你触发后生成，不会自动建议")
                    color: AppTheme.textSecondary
                    font.pixelSize: AppTheme.fontSizeMicro
                }
            }
            Item {
                Layout.fillWidth: true
            }
            DK.Icon {
                name: "circleFill"
                color: AppTheme.success
                size: AppTheme.iconSizeXs
            }
        }
        Panel {
            Layout.fillWidth: true
            Layout.preferredHeight: 96
            ColumnLayout {
                anchors.fill: parent
                anchors.margins: AppTheme.spacingMd
                spacing: AppTheme.spacingSm
                Text {
                    text: qsTr("当前对象")
                    color: AppTheme.textTertiary
                    font.pixelSize: AppTheme.fontSizeMicro
                    font.letterSpacing: AppTheme.labelLetterSpacing
                }
                Text {
                    text: root.currentObject.title
                    color: AppTheme.textPrimary
                    font.pixelSize: AppTheme.fontSizeTitle4
                    font.bold: true
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                }
                Text {
                    text: qsTr("项目规则固定包含 · 参考资料可选")
                    color: AppTheme.textTertiary
                    font.pixelSize: AppTheme.fontSizeMicro
                    wrapMode: Text.Wrap
                }
            }
        }
        RowLayout {
            Layout.fillWidth: true
            Text {
                text: qsTr("参考资料")
                color: AppTheme.textPrimary
                font.pixelSize: AppTheme.fontSizeBodySmall
                font.bold: true
            }
            Item {
                Layout.fillWidth: true
            }
            Text {
                text: qsTr("当前对象固定包含")
                color: AppTheme.textTertiary
                font.pixelSize: AppTheme.fontSizeMicro
            }
        }
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 44
            radius: AppTheme.panelRadius
            color: AppTheme.surfaceContainer
            border.color: AppTheme.outlineVariant
            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: AppTheme.spacingSm
                anchors.rightMargin: AppTheme.spacingSm
                Text {
                    text: UiState.aiReferenceIds.length
                        ? qsTr("已选 %1 项 · 约 %2 字").arg(UiState.aiReferenceIds.length)
                            .arg(root.referenceWordCount)
                        : qsTr("未选择参考资料")
                    color: AppTheme.textSecondary
                    font.pixelSize: AppTheme.fontSizeCaption
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                }
                DK.Icon {
                    name: "accept"
                    color: AppTheme.success
                    size: AppTheme.iconSizeXs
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
            onEdited: function(text) { promptText = text }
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
            color: AppTheme.textPrimary
            font.pixelSize: AppTheme.fontSizeBodySmall
            font.bold: true
        }
        DK.TextArea {
            id: candidateView
            Layout.fillWidth: true
            Layout.fillHeight: true
            text: root.candidate
            color: AppTheme.textSecondary
            font.pixelSize: AppTheme.fontSizeBodySmall
            wrapMode: TextEdit.Wrap
            selectByMouse: true
            placeholderText: qsTr("生成结果将在这里显示。不会自动写入。")
            placeholderTextColor: AppTheme.textTertiary
            background: Rectangle {
                radius: AppTheme.panelRadius
                color: AppTheme.surfaceContainer
                border.color: AppTheme.outlineVariant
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
            color: AppTheme.textTertiary
            font.pixelSize: AppTheme.fontSizeMicro
            wrapMode: Text.Wrap
            Layout.fillWidth: true
            Layout.rightMargin: 82
        }
    }
}

