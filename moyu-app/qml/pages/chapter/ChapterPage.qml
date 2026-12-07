import QtQuick
import QtQuick.Controls as QQC
import QtQuick.Layouts
import MoyuApp
import DesignKit as DK
import "../../api/Utils.js" as ApiUtils

Item {
    id: root
    objectName: "chapterPage"
    property var volumeRows: []
    property var chapterRows: []
    property var currentChapter: ({})
    property var chapterCastRows: []
    property var personaRows: []
    property string loadedChapterId: ""
    property string loadedProjectId: ""
    property string draftBody: ""
    property bool bodyDirty: false
    property bool savingBody: false
    property string loadError: ""
    property string saveError: ""
    readonly property var selectedChapter: Object.assign({}, currentChapter, {
        beats: currentChapter.beats_text || "",
        cast: chapterCastRows.map(link => personaRows.find(row => row.id === link.persona_id)?.name
            || link.persona_id).join("、")
    })
    readonly property int chapterCount: chapterRows.length
    readonly property string chapterTitle: currentChapter.title || ""
    readonly property string chapterStatus: currentChapter.status_code || ""
    readonly property int currentChapterWords: draftBody.replace(/\s/g, "").length

    function orderedChapters() {
        const ranks = new Map(volumeRows.map((row, index) => [row.id, index]))
        return chapterRows.slice().sort((a, b) =>
            (ranks.get(a.volume_id) ?? 999999) - (ranks.get(b.volume_id) ?? 999999)
            || a.sort_order - b.sort_order || a.id.localeCompare(b.id))
    }
    function chapters() {
        return orderedChapters().map((row, index) => ({ itemId: row.id,
            title: row.title, number: index + 1 }))
    }
    function reloadList() {
        if (!UiState.currentProjectId) return
        const scope = { project_id: UiState.currentProjectId }
        const active = [{ field: "is_archive", op: "eq", value: false }]
        try {
            const volumes = EntityAPI.listAll("volumes", { scope: scope, filters: active,
                fields: ["id", "sort_order", "title"],
                sort: [{ field: "sort_order", order: "asc" }] }).rows
            const chapters = EntityAPI.listAll("chapters", { scope: scope, filters: active,
                fields: ["id", "title", "volume_id", "sort_order", "status_code"],
                sort: [{ field: "sort_order", order: "asc" }] }).rows
            volumeRows = volumes
            chapterRows = chapters
            if (!chapters.some(row => row.id === UiState.selectedChapterId))
                UiState.selectedChapterId = orderedChapters()[0]?.id || ""
            loadError = ""
        } catch (error) { loadError = ApiUtils.userMessage(error, qsTr("加载章节列表失败")) }
    }
    function reloadCurrent() {
        const id = UiState.selectedChapterId
        if (!id) {
            currentChapter = ({})
            loadedChapterId = ""
            loadedProjectId = ""
            draftBody = ""
            chapterCastRows = []
            return
        }
        try {
            const chapter = EntityAPI.get("chapters", id, { project_id: UiState.currentProjectId })
            const cast = WritingAPI.chapterCast(id)
            const people = EntityAPI.listAll("personas", {
                scope: { project_id: UiState.currentProjectId },
                fields: ["id", "name"]
            }).rows
            currentChapter = chapter
            chapterCastRows = cast
            personaRows = people
            loadedChapterId = id
            loadedProjectId = UiState.currentProjectId
            if (!bodyDirty) draftBody = chapter.body || ""
            loadError = ""
        } catch (error) { loadError = ApiUtils.userMessage(error, qsTr("加载正文失败")) }
    }
    function flushPendingEdits() {
        bodySaveTimer.stop()
        if (!bodyDirty || !loadedChapterId) return true
        const chapterId = loadedChapterId
        const projectId = loadedProjectId
        const body = draftBody
        savingBody = true
        try {
            EntityAPI.update("chapters", chapterId, { body: body },
                { project_id: projectId })
            bodyDirty = false
            if (loadedChapterId === chapterId)
                currentChapter = Object.assign({}, currentChapter, { body: body })
            saveError = ""
            return true
        } catch (error) {
            saveError = ApiUtils.userMessage(error, qsTr("保存正文失败，请重试"))
            return false
        } finally {
            savingBody = false
        }
    }
    function updateChapterField(field, value) {
        const column = { title: "title", summary: "summary", beats: "beats_text",
            emotion: "emotion", dialogue: "dialogue", focus: "focus",
            status_code: "status_code" }[field]
        if (!column || !loadedChapterId || (column === "title" && !String(value).trim())) return false
        try {
            EntityAPI.update("chapters", loadedChapterId, { [column]: value },
                { project_id: UiState.currentProjectId })
            saveError = ""
            return true
        } catch (error) {
            saveError = ApiUtils.userMessage(error, qsTr("保存章节失败"))
            return false
        }
    }
    function selectChapter(id) {
        if (id === UiState.selectedChapterId) return
        if (!flushPendingEdits()) return
        UiState.selectedChapterId = id
    }
    Timer { id: bodySaveTimer; interval: 500; onTriggered: root.flushPendingEdits() }
    Component.onCompleted: { reloadList(); reloadCurrent() }
    Connections {
        target: UiState
        function onSelectedChapterIdChanged() {
            if (root.loadedChapterId !== UiState.selectedChapterId) {
                if (!root.flushPendingEdits()) {
                    UiState.selectedChapterId = root.loadedChapterId
                    return
                }
                root.reloadCurrent()
            }
        }
        function onCurrentProjectIdChanged() { root.reloadList(); root.reloadCurrent() }
    }
    Connections {
        target: DataChanges
        function onChanged(entityKey, scope) {
            if (scope?.project_id && scope.project_id !== UiState.currentProjectId) return
            if (root.savingBody && entityKey === "chapters") return
            if (["volumes", "chapters"].includes(entityKey)) {
                root.reloadList()
                if (entityKey === "chapters") root.reloadCurrent()
            } else if (entityKey === "personas") root.reloadCurrent()
        }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: AppTheme.pageMargin
        spacing: AppTheme.pageSpacing

        RowLayout {
            visible: root.loadError !== "" || root.saveError !== ""
            Layout.fillWidth: true
            Text { Layout.fillWidth: true; text: root.saveError || root.loadError;
                color: AppTheme.dangerText; wrapMode: Text.Wrap }
            DK.Button { text: qsTr("重试"); onClicked: {
                if (root.bodyDirty) root.flushPendingEdits()
                else { root.reloadList(); root.reloadCurrent() }
            } }
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: AppTheme.pageHeaderHeight
            PageHeader {
                Layout.fillHeight: true
                Layout.alignment: Qt.AlignTop
                eyebrow: qsTr("WORKFLOW / 04")
                title: qsTr("章节")
                description: qsTr("正文与章节大纲绑定；章节创建与排序在大纲中完成。")
            }
            Item {
                Layout.fillWidth: true
            }
            DK.Button {
                objectName: "outlineDrawerToggle"
                iconName: UiState.outlineDrawerState === UiState.drawerOpen
                          ? "chevronUp" : "chevronDown"
                iconOnRight: true
                text: UiState.outlineDrawerState === UiState.drawerOpen
                      ? qsTr("收起大纲") : qsTr("本章大纲")
                onClicked: UiState.outlineDrawerState = UiState.outlineDrawerState === UiState.drawerOpen
                           ? UiState.drawerClosed : UiState.drawerOpen
                Layout.alignment: Qt.AlignBottom
            }
            DK.Button {
                iconName: "readingMode"
                text: qsTr("阅读")
                primary: true
                onClicked: UiState.requestReader(UiState.selectedChapterId)
                Layout.alignment: Qt.AlignBottom | Qt.AlignRight
            }
        }
        Item {
            id: editorArea
            Layout.fillWidth: true
            Layout.fillHeight: true
            RowLayout {
                anchors.fill: parent
                spacing: AppTheme.sectionSpacing
            Panel {
                Layout.preferredWidth: root.width < 1320 ? 155 : 185
                Layout.fillHeight: true
                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: AppTheme.panelPadding
                    spacing: AppTheme.controlSpacing
                    RowLayout {
                        Layout.fillWidth: true
                        Text {
                            text: qsTr("章节正文")
                            color: AppTheme.text
                            font.pixelSize: 13
                            font.bold: true
                        }
                        Item {
                            Layout.fillWidth: true
                        }
                        Text {
                            text: root.chapterCount
                            color: AppTheme.dim
                            font.pixelSize: 10
                        }
                    }
                    ListView {
                        id: chapterList
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        model: root.chapters()
                        clip: true
                        spacing: 3
                        delegate: Rectangle {
                            required property string itemId
                            required property string title
                            required property int number
                            width: chapterList.width
                            height: 52
                            radius: AppTheme.panelRadius
                            color: itemId === UiState.selectedChapterId ? AppTheme.blueWash : chapterMouse.containsMouse ? AppTheme.panelRaised : "transparent"
                            Column {
                                anchors.fill: parent
                                anchors.margins: 8
                                spacing: 3
                                Text {
                                    text: qsTr("第 ") + number + " 章"
                                    color: AppTheme.dim
                                    font.pixelSize: 9
                                }
                                Text {
                                    text: title
                                    color: AppTheme.text
                                    font.pixelSize: 11
                                    elide: Text.ElideRight
                                    width: parent.width
                                }
                            }
                            MouseArea {
                                id: chapterMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                onClicked: root.selectChapter(itemId)
                            }
                        }
                    }
                    Text {
                        text: qsTr("新增与排序请前往「大纲 > 章节大纲」")
                        color: AppTheme.dim
                        font.pixelSize: 9
                        wrapMode: Text.Wrap
                        Layout.fillWidth: true
                    }
                }
            }
            Panel {
                Layout.fillWidth: true
                Layout.fillHeight: true
                ColumnLayout {
                    anchors.fill: parent
                    spacing: 0
                    RowLayout {
                        Layout.fillWidth: true
                        Layout.margins: 13
                        spacing: 7
                        QQC.TextField {
                            Layout.fillWidth: true
                            text: root.chapterTitle
                            onTextEdited: root.updateChapterField("title", text)
                            color: AppTheme.text
                            font.pixelSize: 14
                            font.bold: true
                            background: Rectangle {
                                color: "transparent"
                            }
                        }
                        CompactButton {
                            objectName: "outlineDrawerClose"
                            text: qsTr("B")
                            onClicked: UiState.notifyUser("段落加粗格式由编辑控件提供")
                        }
                        CompactButton {
                            text: qsTr("I")
                            onClicked: UiState.notifyUser("斜体格式由编辑控件提供")
                        }
                        CompactButton {
                            text: qsTr("❝")
                            onClicked: UiState.notifyUser("引用格式由编辑控件提供")
                        }
                    }
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 1
                        color: AppTheme.border
                    }
                    DK.TextArea {
                        id: bodyEditor
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        Layout.leftMargin: 22
                        Layout.rightMargin: 22
                        Layout.topMargin: 16
                        Layout.bottomMargin: 10
                        text: root.draftBody
                        color: AppTheme.text
                        font.pixelSize: 15
                        font.family: "Microsoft YaHei"
                        wrapMode: TextEdit.Wrap
                        selectByMouse: true
                        persistentSelection: true
                        placeholderText: qsTr("从这里开始写正文…")
                        placeholderTextColor: AppTheme.dim
                        background: Rectangle {
                            color: "transparent"
                        }
                        onTextChanged: {
                            if (text !== root.draftBody) {
                                root.draftBody = text
                                root.bodyDirty = true
                                bodySaveTimer.restart()
                            }
                        }
                    }
                    Panel {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 43
                        color: AppTheme.sidebar
                        topLeftRadius :0
                        topRightRadius:0
                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 15
                            anchors.rightMargin: 15
                            Text {
                                text: root.currentChapterWords + " 字 · 当前会话暂存"
                                color: AppTheme.dim
                                font.pixelSize: 10
                            }
                            Item {
                                Layout.fillWidth: true
                            }
                            DK.ComboBox {
                                id: statusBox
                                model: ["草稿", "待审阅", "已定稿"]
                                currentIndex: Math.max(0, model.indexOf(root.chapterStatus))
                                onActivated: root.updateChapterField("status_code", currentText)
                                implicitWidth: 115
                                implicitHeight: 30
                            }
                        }
                    }
                }
            }
            }
            Rectangle {
                visible: UiState.outlineDrawerState === UiState.drawerOpen
                anchors.fill: parent
                color: AppTheme.scrim
                z: 2
                MouseArea {
                    anchors.fill: parent
                    onClicked: UiState.outlineDrawerState = UiState.drawerClosed
                }
            }
            Panel {
                id: chapterDrawerCard
                visible: UiState.outlineDrawerState === UiState.drawerOpen
                width: Math.min(520, Math.max(340, editorArea.width * 0.43))
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                anchors.right: parent.right
                anchors.margins: 8
                z: 3
                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: AppTheme.panelPadding
                    spacing: AppTheme.controlSpacing
                    RowLayout {
                        Layout.fillWidth: true
                        Text {
                            text: qsTr("本章大纲")
                            color: AppTheme.text
                            font.pixelSize: 15
                            font.bold: true
                        }
                        Item { Layout.fillWidth: true }
                        CompactButton {
                            iconName: "cancel"
                            QQC.ToolTip.text: qsTr("关闭大纲")
                            QQC.ToolTip.visible: hovered
                            onClicked: UiState.outlineDrawerState = UiState.drawerClosed
                        }
                    }
                    Text {
                        text: qsTr("与大纲模块共享同一章节身份")
                        color: AppTheme.dim
                        font.pixelSize: 10
                    }
                    DK.ScrollView {
                        id: drawerScroll
                        scrollBarEdgeItem: chapterDrawerCard
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        clip: true
                        contentWidth: availableWidth
                        ColumnLayout {
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.top: parent.top
                            spacing: AppTheme.controlSpacing
                            FieldMultiLine {
                                Layout.fillWidth: true
                                label: "章节内容 / 目标"
                                value: root.selectedChapter.summary || ""
                                fieldHeight: 75
                                onEdited: text => root.updateChapterField("summary", text)
                            }
                            FieldMultiLine {
                                Layout.fillWidth: true
                                label: "节拍（每行一项）"
                                value: root.selectedChapter.beats || ""
                                fieldHeight: 85
                                onEdited: text => root.updateChapterField("beats", text)
                            }
                            Text {
                                text: qsTr("登场人物")
                                color: AppTheme.muted
                                font.pixelSize: 11
                                font.bold: true
                            }
                            Text {
                                Layout.fillWidth: true
                                text: root.selectedChapter.cast || "尚未设置登场人物"
                                color: AppTheme.blue
                                font.pixelSize: 11
                                wrapMode: Text.Wrap
                            }
                            CompactButton {
                                objectName: "chapterCastPicker"
                                text: qsTr("选择人物 / 临时角色")
                                enabled: !!root.selectedChapter.id
                                onClicked: UiState.requestCastDialog(root.selectedChapter.id)
                            }
                            FieldMultiLine {
                                Layout.fillWidth: true
                                label: "情绪方向"
                                value: root.selectedChapter.emotion || ""
                                fieldHeight: 60
                                onEdited: text => root.updateChapterField("emotion", text)
                            }
                            FieldMultiLine {
                                Layout.fillWidth: true
                                label: "主要对话方向"
                                value: root.selectedChapter.dialogue || ""
                                fieldHeight: 60
                                onEdited: text => root.updateChapterField("dialogue", text)
                            }
                            FieldMultiLine {
                                Layout.fillWidth: true
                                label: "写作重点"
                                value: root.selectedChapter.focus || ""
                                fieldHeight: 60
                                onEdited: text => root.updateChapterField("focus", text)
                            }
                        }
                    }
                    DK.Button {
                        text: qsTr("在大纲中完整编辑")
                        Layout.fillWidth: true
                        onClicked: {
                            UiState.outlineDrawerState = UiState.drawerClosed;
                            UiState.module = "outline";
                        }
                    }
                }
            }
        }
    }
}

