import QtQuick
import QtQuick.Controls as QQC
import QtQuick.Layouts
import MoyuApp
import DesignKit as DK
import "../../api/Utils.js" as ApiUtils
import "../../presentation/StoryLists.js" as StoryLists
DK.Popup {
    modalScrimColor: AppTheme.scrim
    modelessScrimColor: AppTheme.scrimModeless
    id: root
    objectName: "castDialog"
    property Item returnFocusItem
    property var dialog: ({ active: false, selectedIds: [], filter: "all", search: "" })
    property var chapter: ({})
    property var personaRows: []
    property var chapterCastRows: []
    property string loadError: ""
    property string saveError: ""

    function reloadData(chapterId) {
        if (!chapterId || !UiState.currentProjectId) return false
        try {
            const selectedChapter = EntityAPI.get("chapters", chapterId,
                { project_id: UiState.currentProjectId })
            const people = EntityAPI.listAll("personas", {
                scope: { project_id: UiState.currentProjectId },
                filters: [{ field: "is_archive", op: "eq", value: false }]
            }).rows
            const links = WritingAPI.projectLinks(UiState.currentProjectId)
            chapter = selectedChapter
            personaRows = people
            chapterCastRows = links.chapterCast || []
            loadError = ""
            return true
        } catch (error) {
            loadError = ApiUtils.userMessage(error, qsTr("加载登场人物失败"))
            return false
        }
    }
    function characterById(id) { return StoryLists.characterRecord(personaRows, id) }

    function openFor(chapterId) {
        saveError = ""
        if (!reloadData(chapterId)) {
            dialog = { active: true, chapterId: chapterId, chapterLabel: "",
                selectedIds: [], selectedCount: 0, visibleCount: 0,
                filter: "all", search: "" }
            open()
            return false
        }
        const selected = chapterCastRows
            .filter(row => row.chapter_id === chapterId).map(row => row.persona_id)
        dialog = { active: true, chapterId: chapterId, chapterLabel: chapter.title,
            selectedIds: selected, selectedCount: selected.length,
            visibleCount: personaRows.length,
            filter: "all", search: "" }
        open()
        return true
    }

    function visiblePeople(state) {
        const needle = (state.search || "").toLocaleLowerCase()
        return personaRows.filter(row => (state.filter === "all"
            || (state.filter === "npc" ? row.profile_kind === "npc"
                                          : row.profile_kind !== "npc"))
            && (!needle || (row.name + " " + row.role + " " + row.tags_text
                + " " + row.summary_text).toLocaleLowerCase().includes(needle)))
    }

    function updateDialog(fields) {
        const next = Object.assign({}, dialog, fields)
        next.visibleCount = visiblePeople(next).length
        next.selectedCount = next.selectedIds.length
        dialog = next
    }

    function castChoices() {
        if (loadError !== "") return []
        return visiblePeople(dialog).map(row => ({ record: {
            id: row.id, title: row.name, subtitle: row.role || row.summary_text,
            color: row.color, selected: dialog.selectedIds.includes(row.id),
            previewing: dialog.previewId === row.id
        } }))
    }

    function toggleCastChoice(id, checked) {
        if (!personaRows.some(row => row.id === id)) return
        const selected = dialog.selectedIds.filter(item => item !== id)
        if (checked) selected.push(id)
        updateDialog({ selectedIds: selected })
    }

    function previewCastChoice(id) {
        const person = characterById(id)
        if (!person.id) return ({})
        updateDialog({ previewId: id, preview: person,
            previewKind: person.type === "npc" ? "npc" : "profile",
            profileText: person.summary || person.background || "",
            usage: chapterCastRows.filter(row => row.persona_id === id).length })
        return person
    }

    function beginNewNpc() {
        updateDialog({ previewId: "", preview: { title: "", role: "",
            intro: "", appearance: "" }, previewKind: "new" })
    }

    function setCastNpcField(field, value) {
        if (!["title", "role", "intro", "appearance"].includes(field)
                || !dialog.preview) return
        updateDialog({ preview: Object.assign({}, dialog.preview, { [field]: value }) })
    }

    function setCastFilter(filter) { updateDialog({ filter: filter }) }
    function setCastSearch(text) { updateDialog({ search: text || "" }) }

    function addNpc() {
        if (!dialog.chapterId || loadError !== "") return false
        const draft = dialog.preview || ({})
        const name = (draft.title || "").trim()
        if (!name) { saveError = qsTr("人物名称不能为空"); return false }
        try {
            const row = EntityAPI.create("personas", { profile_kind: "npc", name: name,
                role: draft.role || "", intro: draft.intro || "",
                appearance: draft.appearance || "" }, { project_id: UiState.currentProjectId })
            reloadData(dialog.chapterId)
            updateDialog({ selectedIds: dialog.selectedIds.concat([row.id]),
                previewId: row.id, preview: characterById(row.id), previewKind: "npc" })
            saveError = ""
            return true
        } catch (error) { saveError = ApiUtils.userMessage(error, qsTr("新建临时角色失败")); return false }
    }

    function promoteNpc() {
        const id = dialog.previewId
        if (!id) return false
        try {
            EntityAPI.update("personas", id, { profile_kind: "character" },
                { project_id: UiState.currentProjectId })
            reloadData(dialog.chapterId)
            updateDialog({ preview: characterById(id), previewKind: "profile" })
            saveError = ""
            return true
        } catch (error) { saveError = ApiUtils.userMessage(error, qsTr("升级人物卡失败")); return false }
    }

    function removeCastChoiceFromChapter() {
        if (dialog.previewId) toggleCastChoice(dialog.previewId, false)
    }

    function confirmCastDialog() {
        if (!dialog.chapterId || loadError !== "") return false
        try {
            WritingAPI.setChapterCast(dialog.chapterId, dialog.selectedIds)
            saveError = ""
            return true
        } catch (error) { saveError = ApiUtils.userMessage(error, qsTr("保存登场人物失败")); return false }
    }
    Connections {
        target: DataChanges
        function onChanged(entityKey, scope) {
            if (root.visible && ["personas", "chapters"].includes(entityKey)
                    && (!scope?.project_id || scope.project_id === UiState.currentProjectId))
                root.loadError ? root.openFor(root.dialog.chapterId)
                               : root.reloadData(root.dialog.chapterId)
        }
    }

    parent: QQC.Overlay.overlay
    width: Math.min(1000, parent ? parent.width - 32 : 1000)
    height: Math.min(730, parent ? parent.height * 0.9 : 730)
    x: parent ? Math.round((parent.width - width) / 2) : 0
    y: parent ? Math.round((parent.height - height) / 2) : 0
    modal: true
    focus: true
    padding: 0
    closePolicy: QQC.Popup.CloseOnEscape | QQC.Popup.CloseOnPressOutside
    onOpened: castSearch.forceActiveFocus()
    onClosed: {
        dialog = { active: false, selectedIds: [], filter: "all", search: "" };
        loadError = "";
        saveError = "";
        if (returnFocusItem && returnFocusItem.visible)
            returnFocusItem.forceActiveFocus();
        returnFocusItem = null;
    }

    contentItem: ColumnLayout {
        spacing: 0
        RowLayout {
            visible: root.loadError !== "" || root.saveError !== ""
            Layout.fillWidth: true
            Layout.leftMargin: 16
            Layout.rightMargin: 16
            Text {
                Layout.fillWidth: true
                text: root.saveError || root.loadError
                color: AppTheme.dangerText
                wrapMode: Text.Wrap
            }
            CompactButton {
                visible: root.loadError !== ""
                text: qsTr("重试")
                onClicked: root.openFor(root.dialog.chapterId)
            }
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
                Text { text: qsTr("本章登场人物"); color: AppTheme.text; font.pixelSize: 18; font.bold: true }
                Text { width: parent.width; text: root.dialog.chapterLabel || ""; color: AppTheme.dim; font.pixelSize: 11; elide: Text.ElideRight }
            }
            CompactButton {
                objectName: "castDialogClose"
                anchors.right: parent.right
                anchors.rightMargin: 14
                anchors.verticalCenter: parent.verticalCenter
                iconName: "cancel"
                onClicked: root.close()
            }
        }
        Rectangle { Layout.fillWidth: true; Layout.preferredHeight: 1; color: AppTheme.border }

        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.margins: 13
            spacing: 12

            Rectangle {
                Layout.preferredWidth: Math.max(260, root.width * 0.45)
                Layout.fillHeight: true
                radius: 10
                color: AppTheme.sidebar
                border.color: AppTheme.borderStrong
                clip: true
                ColumnLayout {
                    anchors.fill: parent
                    spacing: 0
                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.margins: 10
                        spacing: 8
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 5
                            Repeater {
                                model: [
                                    {key: "all", label: "全部"},
                                    {key: "profile", label: "人物卡"},
                                    {key: "npc", label: "临时角色"}
                                ]
                                delegate: CompactButton {
                                    required property var modelData
                                    text: modelData.label
                                    primary: root.dialog.filter === modelData.key
                                    onClicked: root.setCastFilter(modelData.key)
                                }
                            }
                            Item { Layout.fillWidth: true }
                        }
                        DK.SearchField {
                            id: castSearch
                            objectName: "castSearch"
                            Layout.fillWidth: true
                            Layout.preferredHeight: 38
                            text: root.dialog.search || ""
                            placeholderText: qsTr("搜索姓名、身份、标签或描写")
                            font.pixelSize: 12
                            onTextEdited: root.setCastSearch(text)
                        }
                        Text {
                            text: qsTr("%1 项 · 本章已选 %2 人").arg(root.dialog.visibleCount).arg(root.dialog.selectedCount)
                            color: AppTheme.dim
                            font.pixelSize: 10
                        }
                    }
                    Rectangle { Layout.fillWidth: true; Layout.preferredHeight: 1; color: AppTheme.border }
                    ListView {
                        id: castList
                        objectName: "castList"
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        Layout.margins: 7
                        clip: true
                        spacing: 3
                        model: root.castChoices()
                        delegate: Rectangle {
                            id: castRow
                            required property var record
                            width: castList.width - 14
                            height: 58
                            radius: 7
                            color: record.previewing ? AppTheme.selection : "transparent"
                            border.color: record.previewing ? AppTheme.selectionBorder : "transparent"
                            RowLayout {
                                anchors.fill: parent
                                anchors.margins: 6
                                spacing: 8
                                DK.CheckBox {
                                    objectName: "castChoice-" + castRow.record.id
                                    checked: castRow.record.selected
                                    onClicked: root.toggleCastChoice(castRow.record.id, checked)
                                }
                                Rectangle {
                                    Layout.preferredWidth: 32
                                    Layout.preferredHeight: 32
                                    radius: 10
                                    color: castRow.record.color || AppTheme.violet
                                    Text {
                                        anchors.centerIn: parent
                                        text: castRow.record.title ? castRow.record.title.slice(0, 1) : "?"
                                        color: AppTheme.background
                                        font.bold: true
                                    }
                                }
                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 3
                                    Text {
                                        Layout.fillWidth: true
                                        text: castRow.record.title
                                        color: AppTheme.text
                                        font.pixelSize: 12
                                        font.bold: true
                                        elide: Text.ElideRight
                                    }
                                    Text {
                                        Layout.fillWidth: true
                                        text: castRow.record.subtitle
                                        color: AppTheme.dim
                                        font.pixelSize: 10
                                        elide: Text.ElideRight
                                    }
                                }
                                CompactButton {
                                    text: qsTr("详情")
                                    onClicked: root.previewCastChoice(castRow.record.id)
                                }
                            }
                        }
                        footer: Text {
                            width: castList.width
                            visible: root.dialog.visibleCount === 0
                            text: qsTr("没有符合条件的人物；可调整筛选，或新建临时角色。")
                            color: AppTheme.dim
                            font.pixelSize: 11
                            wrapMode: Text.Wrap
                            padding: 12
                        }
                    }
                    Rectangle { Layout.fillWidth: true; Layout.preferredHeight: 1; color: AppTheme.border }
                    CompactButton {
                        objectName: "newNpcButton"
                        enabled: root.loadError === ""
                        Layout.margins: 9
                        iconName: "add"
                        text: qsTr("新建临时角色")
                        onClicked: root.beginNewNpc()
                    }
                }
            }

            Rectangle {
                id: castDetailCard
                Layout.fillWidth: true
                Layout.fillHeight: true
                radius: 10
                color: AppTheme.sidebar
                border.color: AppTheme.borderStrong
                clip: true
                DK.ScrollView {
                    id: detailScroll
                    scrollBarEdgeItem: castDetailCard
                    anchors.fill: parent
                    anchors.margins: 14
                    contentWidth: availableWidth
                    ColumnLayout {
                        width: Math.max(0, detailScroll.availableWidth - 2)
                        spacing: 10
                        Text {
                            Layout.fillWidth: true
                            text: root.dialog.previewKind === "new" ? qsTr("新建临时角色")
                                : root.dialog.previewKind === "empty" ? qsTr("人物详情")
                                : (root.dialog.preview ? root.dialog.preview.title : "")
                            color: AppTheme.text
                            font.pixelSize: 17
                            font.bold: true
                            wrapMode: Text.Wrap
                        }
                        Text {
                            Layout.fillWidth: true
                            text: root.dialog.previewKind === "new"
                                ? qsTr("可以跨章复用；添加后仍需确认名单才会保存。")
                                : root.dialog.previewKind === "npc"
                                  ? qsTr("临时角色 · 已在 %1 章使用；修改会同步到引用章节。").arg(root.dialog.usage)
                                  : root.dialog.previewKind === "profile" ? qsTr("完整人物卡 · 这里只读预览") : qsTr("点击左侧的详情查看档案，勾选决定是否登场。")
                            color: AppTheme.dim
                            font.pixelSize: 11
                            wrapMode: Text.Wrap
                        }
                        Text {
                            visible: root.dialog.previewKind === "profile"
                            Layout.fillWidth: true
                            text: root.dialog.profileText || qsTr("暂无详细资料")
                            color: AppTheme.muted
                            font.pixelSize: 12
                            lineHeight: 1.65
                            wrapMode: Text.Wrap
                        }
                        ColumnLayout {
                            visible: root.dialog.previewKind === "npc" || root.dialog.previewKind === "new"
                            Layout.fillWidth: true
                            spacing: 9
                            QQC.TextField {
                                id: npcName
                                objectName: "npcName"
                                Layout.fillWidth: true
                                Layout.preferredHeight: 38
                                text: root.dialog.preview ? root.dialog.preview.title || "" : ""
                                placeholderText: qsTr("姓名（必填）")
                                color: AppTheme.text
                                placeholderTextColor: AppTheme.dim
                                onTextEdited: root.setCastNpcField("title", text)
                                background: Rectangle { radius: 7; color: AppTheme.inputBackground; border.color: npcName.activeFocus ? AppTheme.blue : AppTheme.borderStrong }
                            }
                            QQC.TextField {
                                id: npcRole
                                Layout.fillWidth: true
                                Layout.preferredHeight: 38
                                text: root.dialog.preview ? root.dialog.preview.role || "" : ""
                                placeholderText: qsTr("身份 / 角色")
                                color: AppTheme.text
                                placeholderTextColor: AppTheme.dim
                                onTextEdited: root.setCastNpcField("role", text)
                                background: Rectangle { radius: 7; color: AppTheme.inputBackground; border.color: npcRole.activeFocus ? AppTheme.blue : AppTheme.borderStrong }
                            }
                            DK.TextArea {
                                id: npcIntro
                                Layout.fillWidth: true
                                Layout.preferredHeight: 92
                                text: root.dialog.preview ? root.dialog.preview.intro || "" : ""
                                placeholderText: qsTr("简单介绍、动机与故事作用")
                                color: AppTheme.text
                                placeholderTextColor: AppTheme.dim
                                wrapMode: TextEdit.Wrap
                                onTextChanged: if (activeFocus) root.setCastNpcField("intro", text)
                                background: Rectangle { radius: 7; color: AppTheme.inputBackground; border.color: npcIntro.activeFocus ? AppTheme.blue : AppTheme.borderStrong }
                            }
                            DK.TextArea {
                                id: npcAppearance
                                Layout.fillWidth: true
                                Layout.preferredHeight: 92
                                text: root.dialog.preview ? root.dialog.preview.appearance || "" : ""
                                placeholderText: qsTr("外貌与可辨识特征")
                                color: AppTheme.text
                                placeholderTextColor: AppTheme.dim
                                wrapMode: TextEdit.Wrap
                                onTextChanged: if (activeFocus) root.setCastNpcField("appearance", text)
                                background: Rectangle { radius: 7; color: AppTheme.inputBackground; border.color: npcAppearance.activeFocus ? AppTheme.blue : AppTheme.borderStrong }
                            }
                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 7
                                CompactButton {
                                    visible: root.dialog.previewKind === "new"
                                    objectName: "addNpcDraft"
                                    text: qsTr("添加并选入本章")
                                    primary: true
                                    onClicked: root.addNpc()
                                }
                                CompactButton {
                                    visible: root.dialog.previewKind === "npc"
                                    objectName: "promoteNpc"
                                    text: qsTr("升级为人物卡")
                                    onClicked: root.promoteNpc()
                                }
                                CompactButton {
                                    visible: root.dialog.previewKind === "npc"
                                    text: qsTr("移出本章名单")
                                    onClicked: root.removeCastChoiceFromChapter()
                                }
                            }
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
                text: qsTr("人物卡与临时角色均可跨章选用")
                color: AppTheme.dim
                font.pixelSize: 10
                elide: Text.ElideRight
            }
            CompactButton { text: qsTr("取消"); onClicked: root.close() }
            CompactButton {
                objectName: "confirmCast"
                enabled: root.loadError === ""
                text: qsTr("确认登场名单")
                primary: true
                onClicked: { if (root.confirmCastDialog()) root.close() }
            }
        }
    }
}

