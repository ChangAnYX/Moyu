import QtQuick
import QtQuick.Controls as QQC
import QtQuick.Layouts
import MoyuApp
import DesignKit as DK
import "../../presentation/WorkspaceProjection.js" as Projection
import "../../api/Utils.js" as ApiUtils

DK.Popup {
    modalScrimColor: AppTheme.scrim
    modelessScrimColor: AppTheme.scrimModeless
    id: root
    objectName: "referenceDialog"
    property Item returnFocusItem
    property var dialog: ({ active: false, choices: [], scopes: [], selectedIds: [] })
    property var projectRow: ({})
    property var volumeRows: []
    property var chapterRows: []
    property var sceneRows: []
    property var personaRows: []
    property var loreRows: []
    property string loadError: ""
    signal selectionConfirmed(var ids)

    function reloadData() {
        if (!UiState.currentProjectId) return false
        const scope = { project_id: UiState.currentProjectId }
        const active = [{ field: "is_archive", op: "eq", value: false }]
        try {
            const project = EntityAPI.get("projects", UiState.currentProjectId)
            const volumes = EntityAPI.listAll("volumes", { scope: scope, filters: active,
                fields: ["id", "title", "outline_text"] }).rows
            const chapters = EntityAPI.listAll("chapters", { scope: scope, filters: active,
                fields: ["id", "title", "summary", "body", "volume_id"] }).rows
            const scenes = EntityAPI.listAll("scenes", { scope: scope, filters: active,
                fields: ["id", "title", "summary", "chapter_id"] }).rows
            const people = EntityAPI.listAll("personas", { scope: scope, filters: active,
                fields: ["id", "name", "summary_text", "identity_text", "background"] }).rows
            const lore = EntityAPI.listAll("lore_entries", { scope: scope, filters: active,
                fields: ["id", "name", "description", "rule_text", "limits_text"] }).rows
            projectRow = project
            volumeRows = volumes
            chapterRows = chapters
            sceneRows = scenes
            personaRows = people
            loreRows = lore
            loadError = ""
            return true
        } catch (error) {
            loadError = ApiUtils.userMessage(error, qsTr("加载参考资料失败"))
            return false
        }
    }

    function currentObject() {
        return Projection.currentObjectReference({ module: UiState.module,
            outlineTier: UiState.outlineTier, volumeId: UiState.outlineVolumeId,
            chapterId: UiState.selectedChapterId, settingTab: UiState.settingTab,
            loreId: UiState.settingLoreId, characterId: UiState.selectedCharacterId },
            { project: projectRow, volumes: volumeRows, chapters: chapterRows,
              personas: personaRows, lore: loreRows })
    }

    function visibleRecords(state) {
        const scope = state.scopes?.[state.scopeIndex]?.id || "project"
        const needle = (state.search || "").toLocaleLowerCase()
        return (state.choices || []).filter(row =>
            (scope !== "chapter" || row.chapterId === UiState.selectedChapterId)
            && (state.selectedOnly ? state.selectedIds.includes(row.id)
                : state.filter === "all" || row.type === state.filter)
            && (!needle || (row.title + " " + row.text).toLocaleLowerCase().includes(needle)))
    }

    function updateDialog(fields) {
        const next = Object.assign({}, dialog, fields)
        const available = new Set(next.choices.map(row => row.id))
        next.selectedIds = [...new Set(next.selectedIds || [])].filter(id => available.has(id))
        const scope = next.scopes?.[next.scopeIndex]?.id || "project"
        const inScope = next.choices.filter(row => scope !== "chapter"
            || row.chapterId === UiState.selectedChapterId)
        next.visibleCount = visibleRecords(next).length
        next.selectedCount = next.selectedIds.length
        next.wordCount = Projection.referenceWordCount(projectRow.ai_rules || "",
            next.choices, next.selectedIds)
        next.filters = [{ id: "all", label: qsTr("全部"), count: inScope.length },
            { id: "selected", label: qsTr("已选"), count: next.selectedCount }]
            .concat(["outline", "body", "scene", "character", "lore"].map(type => ({
                id: type,
                label: ({ outline: qsTr("大纲"), body: qsTr("正文"),
                    scene: qsTr("场景"), character: qsTr("人物"), lore: qsTr("设定") })[type],
                count: inScope.filter(row => row.type === type).length
            })))
        dialog = next
    }

    function openFor() {
        if (!UiState.currentProjectId) return false
        if (!reloadData()) {
            dialog = { active: true, choices: [], scopes: [], selectedIds: [],
                visibleCount: 0, selectedCount: 0, filters: [] }
            open()
            return false
        }
        const scopes = [{ id: "project", label: qsTr("本项目") }]
        if (UiState.selectedChapterId)
            scopes.push({ id: "chapter", label: qsTr("当前章节") })
        const choices = Projection.referenceCatalog(projectRow, volumeRows,
            chapterRows, sceneRows, personaRows, loreRows)
        updateDialog({ active: true, choices: choices, scopes: scopes, scopeIndex: 0,
            selectedIds: UiState.aiReferenceIds, filter: "all", selectedOnly: false,
            search: "", bodyMode: "full", objectLabel: currentObject().title,
            previewId: "", previewTitle: "", previewText: "",
            previewWordCount: 0, previewIsBody: false })
        open()
        return true
    }

    function referenceChoices() {
        return visibleRecords(dialog).map(row => ({ record: Object.assign({}, row, {
            selected: dialog.selectedIds.includes(row.id),
            previewing: dialog.previewId === row.id }) }))
    }

    function setReferenceSearch(text) { updateDialog({ search: text || "" }) }
    function setReferenceScope(id) {
        const index = dialog.scopes.findIndex(scope => scope.id === id)
        if (index >= 0) updateDialog({ scopeIndex: index })
    }
    function setReferenceFilter(id) {
        updateDialog({ filter: id === "selected" ? "all" : id,
            selectedOnly: id === "selected" })
    }
    function selectAllVisibleReferences() {
        const ids = new Set(dialog.selectedIds)
        for (const row of visibleRecords(dialog)) ids.add(row.id)
        updateDialog({ selectedIds: [...ids] })
    }
    function clearReferenceChoices() { updateDialog({ selectedIds: [] }) }
    function toggleReferenceChoice(id, checked) {
        if (!dialog.choices.some(row => row.id === id)) return
        const ids = dialog.selectedIds.filter(value => value !== id)
        if (checked) ids.push(id)
        updateDialog({ selectedIds: ids })
    }
    function previewReferenceChoice(id) {
        let record
        if (id === "fixed:rules") record = { title: qsTr("项目创作规则"),
            text: projectRow.ai_rules || "" }
        else if (id === "fixed:object") record = currentObject()
        else record = dialog.choices.find(row => row.id === id)
        if (!record) return
        const text = dialog.bodyMode === "tail" && id.startsWith("chapter:body:")
            ? record.text.split(/\n\s*\n/).slice(-3).join("\n\n") : record.text
        updateDialog({ previewId: id, previewTitle: record.title,
            previewText: text, previewIsBody: id.startsWith("chapter:body:"),
            previewWordCount: text.replace(/\s/g, "").length })
    }
    function setReferenceBodyMode(mode) {
        updateDialog({ bodyMode: mode === "tail" ? "tail" : "full" })
        if (dialog.previewId) previewReferenceChoice(dialog.previewId)
    }
    function confirmReferenceDialog() {
        if (loadError !== "") return
        selectionConfirmed(dialog.selectedIds)
        close()
    }
    Connections {
        target: DataChanges
        function onChanged(entityKey, scope) {
            if (!root.visible || !["projects", "volumes", "chapters", "scenes",
                                  "personas", "lore_entries"].includes(entityKey)) return
            if (scope?.project_id && scope.project_id !== UiState.currentProjectId) return
            if (root.loadError !== "") { root.openFor(); return }
            if (root.reloadData()) root.updateDialog({ choices: Projection.referenceCatalog(
                root.projectRow, root.volumeRows, root.chapterRows, root.sceneRows,
                root.personaRows, root.loreRows) })
        }
    }

    parent: QQC.Overlay.overlay
    width: Math.min(1100, parent ? parent.width - 32 : 1100)
    height: Math.min(750, parent ? parent.height * 0.9 : 750)
    x: parent ? Math.round((parent.width - width) / 2) : 0
    y: parent ? Math.round((parent.height - height) / 2) : 0
    modal: true
    focus: true
    padding: 0
    closePolicy: QQC.Popup.CloseOnEscape | QQC.Popup.CloseOnPressOutside
    onOpened: referenceSearch.forceActiveFocus()
    onClosed: {
        dialog = { active: false, choices: [], scopes: [], selectedIds: [] };
        loadError = "";
        if (returnFocusItem && returnFocusItem.visible)
            returnFocusItem.forceActiveFocus();
        returnFocusItem = null;
    }

    contentItem: ColumnLayout {
        spacing: 0
        RowLayout {
            visible: root.loadError !== ""
            Layout.fillWidth: true
            Layout.leftMargin: 16
            Layout.rightMargin: 16
            Text {
                Layout.fillWidth: true
                text: root.loadError
                color: AppTheme.dangerText
                wrapMode: Text.Wrap
            }
            CompactButton { text: qsTr("重试"); onClicked: root.openFor() }
        }
        Item {
            Layout.fillWidth: true
            Layout.preferredHeight: 70
            Column {
                anchors.left: parent.left
                anchors.leftMargin: 16
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width - 100
                spacing: 3
                Text { text: qsTr("选择参考资料"); color: AppTheme.text; font.pixelSize: 18; font.bold: true }
                Text { width: parent.width; text: root.dialog.objectLabel || ""; color: AppTheme.dim; font.pixelSize: 11; elide: Text.ElideRight }
            }
            CompactButton {
                objectName: "referenceDialogClose"
                anchors.right: parent.right
                anchors.rightMargin: 14
                anchors.verticalCenter: parent.verticalCenter
                iconName: "cancel"
                onClicked: root.close()
            }
        }
        Rectangle { Layout.fillWidth: true; Layout.preferredHeight: 1; color: AppTheme.border }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.margins: 13
            spacing: 9

            RowLayout {
                Layout.fillWidth: true
                spacing: 7
                DK.SearchField {
                    id: referenceSearch
                    objectName: "referenceSearch"
                    Layout.fillWidth: true
                    Layout.preferredHeight: 36
                    text: root.dialog.search || ""
                    placeholderText: qsTr("搜索标题或全文：人物、设定、大纲、正文…")
                    font.pixelSize: 11
                    onTextEdited: root.setReferenceSearch(text)
                }
                DK.ComboBox {
                    id: scopePicker
                    objectName: "referenceScope"
                    Layout.preferredWidth: 165
                    Layout.preferredHeight: 36
                    model: root.dialog.scopes || []
                    textRole: "label"
                    currentIndex: root.dialog.scopeIndex || 0
                    onActivated: root.setReferenceScope(root.dialog.scopes[index].id)
                }
                CompactButton {
                    objectName: "selectAllReferences"
                    text: qsTr("全选筛选结果")
                    enabled: root.dialog.visibleCount > 0
                    onClicked: root.selectAllVisibleReferences()
                }
                CompactButton {
                    objectName: "clearReferences"
                    text: qsTr("清空已选")
                    onClicked: root.clearReferenceChoices()
                }
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 42
                radius: 8
                color: AppTheme.selection
                border.color: AppTheme.borderStrong
                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 10
                    anchors.rightMargin: 10
                    spacing: 8
                    Text { text: qsTr("固定上下文"); color: AppTheme.violet; font.pixelSize: 10 }
                    CompactButton {
                        text: qsTr("当前对象 · 预览")
                        onClicked: root.previewReferenceChoice("fixed:object")
                    }
                    CompactButton {
                        text: qsTr("项目创作规则 · 预览")
                        onClicked: root.previewReferenceChoice("fixed:rules")
                    }
                    Item { Layout.fillWidth: true }
                }
            }

            Flow {
                Layout.fillWidth: true
                spacing: 5
                Repeater {
                    model: root.dialog.filters || []
                    delegate: CompactButton {
                        required property var modelData
                        text: modelData.label + "  " + modelData.count
                        primary: modelData.id === "selected" ? root.dialog.selectedOnly
                            : modelData.id === "all" ? root.dialog.filter === "all" && !root.dialog.selectedOnly
                            : root.dialog.filter === modelData.id
                        onClicked: root.setReferenceFilter(modelData.id)
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 12

                Rectangle {
                    Layout.preferredWidth: Math.max(300, root.width * 0.47)
                    Layout.fillHeight: true
                    radius: 10
                    color: AppTheme.inputBackground
                    border.color: AppTheme.borderStrong
                    clip: true
                    ListView {
                        id: referenceList
                        objectName: "referenceList"
                        anchors.fill: parent
                        anchors.margins: 7
                        clip: true
                        spacing: 6
                        model: root.referenceChoices()
                        delegate: Rectangle {
                            id: referenceRow
                            required property var record
                            width: referenceList.width - 14
                            height: 69
                            radius: 7
                            color: record.selected ? AppTheme.selection : AppTheme.panelRaised
                            border.color: record.previewing ? AppTheme.blue : record.selected ? AppTheme.selectionBorder : AppTheme.borderStrong
                            RowLayout {
                                anchors.fill: parent
                                anchors.margins: 8
                                spacing: 7
                                DK.CheckBox {
                                    objectName: "referenceChoice-" + referenceRow.record.id
                                    checked: referenceRow.record.selected
                                    onClicked: root.toggleReferenceChoice(referenceRow.record.id, checked)
                                }
                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 4
                                    Text {
                                        Layout.fillWidth: true
                                        text: referenceRow.record.title
                                        color: AppTheme.text
                                        font.pixelSize: 11
                                        font.bold: true
                                        elide: Text.ElideRight
                                    }
                                    Text {
                                        Layout.fillWidth: true
                                        text: referenceRow.record.preview
                                        color: AppTheme.dim
                                        font.pixelSize: 10
                                        elide: Text.ElideRight
                                    }
                                }
                                CompactButton {
                                    text: qsTr("预览")
                                    onClicked: root.previewReferenceChoice(referenceRow.record.id)
                                }
                            }
                        }
                        footer: Text {
                            width: referenceList.width
                            visible: root.dialog.visibleCount === 0
                            text: qsTr("没有符合条件的资料；可更换分类、范围或搜索词。")
                            color: AppTheme.dim
                            font.pixelSize: 11
                            wrapMode: Text.Wrap
                            padding: 12
                        }
                    }
                }

                Panel {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    radius: 10
                    color: AppTheme.panelRaised
                    border.color: AppTheme.borderStrong
                    clip: true
                    ColumnLayout {
                        anchors.fill: parent
                        spacing: 0
                        RowLayout {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 47
                            Layout.leftMargin: 12
                            Layout.rightMargin: 9
                            Text {
                                Layout.fillWidth: true
                                text: root.dialog.previewTitle || "资料预览"
                                color: AppTheme.text
                                font.pixelSize: 12
                                font.bold: true
                                elide: Text.ElideRight
                            }
                            DK.ComboBox {
                                id: bodyModePicker
                                objectName: "referenceBodyMode"
                                visible: root.dialog.previewIsBody || false
                                Layout.preferredWidth: visible ? 128 : 0
                                Layout.preferredHeight: 30
                                model: ["引用全文", "仅末尾三段"]
                                currentIndex: root.dialog.bodyMode === "tail" ? 1 : 0
                                onActivated: root.setReferenceBodyMode(index === 1 ? "tail" : "full")
                            }
                        }
                        Rectangle { Layout.fillWidth: true; Layout.preferredHeight: 1; color: AppTheme.border }
                        DK.ScrollView {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            clip: true
                            DK.TextArea {
                                text: root.dialog.previewText || ""
                                readOnly: true
                                selectByMouse: true
                                wrapMode: TextEdit.Wrap
                                color: AppTheme.muted
                                font.pixelSize: 12
                                leftPadding: 12
                                rightPadding: 12
                                topPadding: 11
                                bottomPadding: 11
                                background: null
                            }
                        }
                        Rectangle { Layout.fillWidth: true; Layout.preferredHeight: 1; color: AppTheme.border }
                        Text {
                            Layout.fillWidth: true
                            Layout.leftMargin: 12
                            Layout.rightMargin: 12
                            Layout.preferredHeight: 30
                            text: root.dialog.previewWordCount + " 字 · "
                                + (root.dialog.previewIsBody
                                    ? (root.dialog.bodyMode === "tail" ? "引用末尾三段" : "引用正文全文")
                                    : "完整资料") + "；预览不会自动勾选。"
                            color: AppTheme.dim
                            font.pixelSize: 10
                            verticalAlignment: Text.AlignVCenter
                            elide: Text.ElideRight
                        }
                    }
                }
            }
        }

        Rectangle { Layout.fillWidth: true; Layout.preferredHeight: 1; color: AppTheme.border }
        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: 62
            Layout.leftMargin: 16
            Layout.rightMargin: 16
            Text {
                Layout.fillWidth: true
                text: qsTr("已选 ") + root.dialog.selectedCount + " 项 · 约 " + root.dialog.wordCount
                    + " 字（含固定上下文）· 列表 " + root.dialog.visibleCount + " 项"
                color: AppTheme.dim
                font.pixelSize: 10
                elide: Text.ElideRight
            }
            CompactButton { text: qsTr("取消"); onClicked: root.close() }
            CompactButton {
                objectName: "confirmReferences"
                enabled: root.loadError === ""
                text: qsTr("确认资料")
                primary: true
                onClicked: root.confirmReferenceDialog()
            }
        }
    }
}

