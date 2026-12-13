import QtQuick
import QtQuick.Layouts
import MoyuApp
import DesignKit as DK
import "../../api/Utils.js" as ApiUtils
import "../../presentation/StoryLists.js" as StoryLists

Item {
    id: root
    objectName: "settingsPage"
    property var personaRows: []
    property var loreRows: []
    property var relationRows: []
    property var eventRows: []
    property var proposalRows: []
    property var volumeRows: []
    property var chapterRows: []
    property string storyLoadError: ""
    property string timelineLoadError: ""
    property string chapterLoadError: ""
    property string storySaveError: ""
    readonly property string loadError: [storyLoadError, timelineLoadError,
        chapterLoadError].filter(Boolean).join(" · ")
    readonly property int characterCount: personaRows.filter(row => row.profile_kind !== "npc").length
    readonly property int loreCount: loreRows.length
    readonly property int chapterCount: chapterRows.length

    function reloadStory() {
        if (!UiState.currentProjectId) return
        const scope = { project_id: UiState.currentProjectId }
        const active = [{ field: "is_archive", op: "eq", value: false }]
        try {
            const people = EntityAPI.listAll("personas", { scope: scope, filters: active,
                sort: [{ field: "name", order: "asc" }] }).rows
            const lore = EntityAPI.listAll("lore_entries", { scope: scope, filters: active,
                sort: [{ field: "name", order: "asc" }] }).rows
            const relations = EntityAPI.listAll("story_relations", { scope: scope, filters: active,
                sort: [{ field: "label", order: "asc" }] }).rows
            personaRows = people
            loreRows = lore
            relationRows = relations
            if (!people.some(row => row.id === UiState.selectedCharacterId))
                UiState.selectedCharacterId = people[0]?.id || ""
            if (!lore.some(row => row.id === selectedLoreId))
                selectedLoreId = lore[0]?.id || ""
            storyLoadError = ""
        } catch (error) { storyLoadError = ApiUtils.userMessage(error, qsTr("加载设定失败")) }
    }
    function reloadTimeline() {
        if (!UiState.currentProjectId) return
        try {
            const proposals = EntityAPI.listAll("change_proposals", {
                scope: { project_id: UiState.currentProjectId },
                sort: [{ field: "created_at_ms", order: "asc" }]
            }).rows.map(row => TimelineAPI.proposal(row))
            const events = TimelineAPI.eventsWithEffects(UiState.currentProjectId)
            proposalRows = proposals
            eventRows = events
            timelineLoadError = ""
        } catch (error) { timelineLoadError = ApiUtils.userMessage(error, qsTr("加载进程失败")) }
    }
    function reloadChapters() {
        if (!UiState.currentProjectId) return
        const scope = { project_id: UiState.currentProjectId }
        const active = [{ field: "is_archive", op: "eq", value: false }]
        try {
            const volumes = EntityAPI.listAll("volumes", { scope: scope, filters: active,
                fields: ["id", "sort_order"], sort: [{ field: "sort_order", order: "asc" }] }).rows
            const chapters = EntityAPI.listAll("chapters", { scope: scope, filters: active,
                fields: ["id", "title", "volume_id", "sort_order"] }).rows
            volumeRows = volumes
            chapterRows = chapters
            chapterLoadError = ""
        } catch (error) { chapterLoadError = ApiUtils.userMessage(error, qsTr("加载章节索引失败")) }
    }
    function reload() { reloadChapters(); reloadStory(); reloadTimeline() }
    function storyNodes() { return StoryLists.storyNodes(personaRows, loreRows) }
    function relationTypes() { return StoryLists.relationTypes(relationRows, personaRows, loreRows) }
    function characterById(id) { return StoryLists.characterRecord(personaRows, id) }
    function loreById(id) { return StoryLists.loreRecord(loreRows, id) }
    function loreAt(index) { return loreById(loreRows[index]?.id || "") }
    function orderedChapters() {
        const ranks = new Map(volumeRows.map((row, index) => [row.id, index]))
        return chapterRows.slice().sort((a, b) =>
            (ranks.get(a.volume_id) ?? 999999) - (ranks.get(b.volume_id) ?? 999999)
            || a.sort_order - b.sort_order || a.id.localeCompare(b.id))
    }
    function chapterById(id) {
        const row = chapterRows.find(item => item.id === id)
        return row ? Object.assign({}, row, { number: orderedChapters().findIndex(item => item.id === id) + 1 }) : ({})
    }
    function chapterAt(index) { return chapterById(orderedChapters()[index]?.id || "") }
    function storyEvents(type, targetId) {
        if (!type) return eventRows
        return eventRows.filter(event => (event.effects || []).some(effect =>
            effect.type === type && (!targetId || effect.targetId === targetId)))
    }
    function changeProposals(chapterId) {
        return proposalRows.filter(row => !chapterId || row.chapter_id === chapterId)
    }
    function characterProgression(id) {
        return StoryTimeline.characterProgression(personaRows.find(row => row.id === id) || ({}),
            eventRows, relationRows)
    }
    function characterState(id, point) {
        return StoryTimeline.characterState(personaRows.find(row => row.id === id) || ({}),
            eventRows, point || ({}))
    }
    function loreState(id, point) {
        return StoryTimeline.loreState(loreRows.find(row => row.id === id) || ({}),
            eventRows, point || ({}))
    }
    function relationState(id, point) {
        return StoryTimeline.relationState(relationRows.find(row => row.id === id) || ({}),
            eventRows, point || ({}))
    }
    function write(action, fallback) {
        try {
            const result = action()
            storySaveError = ""
            return result
        } catch (error) {
            storySaveError = ApiUtils.userMessage(error, fallback)
            UiState.notifyUser(storySaveError)
            return null
        }
    }
    function createNpc(draft) {
        const name = (draft.title || "").trim()
        if (!name || !UiState.currentProjectId) return ""
        return write(() => EntityAPI.create("personas", { profile_kind: "npc",
            name: name, role: draft.role || "", intro: draft.intro || "",
            appearance: draft.appearance || "" }, { project_id: UiState.currentProjectId }),
            qsTr("新建临时角色失败"))?.id || ""
    }
    function promoteNpc(id) {
        if (!id || characterById(id).type !== "npc") return false
        return !!write(() => EntityAPI.update("personas", id,
            { profile_kind: "character" }, { project_id: UiState.currentProjectId }),
            qsTr("升级人物卡失败"))
    }
    function createRelationType(draft) {
        if (!draft || !storyNodes().some(node => node.id === draft.from && node.type === draft.fromType)
                || !storyNodes().some(node => node.id === draft.to && node.type === draft.toType)) return ""
        return write(() => StoryAPI.createRelation({ project_id: UiState.currentProjectId,
            from_kind: draft.fromType, from_id: draft.from, to_kind: draft.toType,
            to_id: draft.to, label: draft.label || "", direction: draft.direction || "both",
            note: draft.note || "", initial_active: !!draft.initialActive }),
            qsTr("创建关系失败"))?.id || ""
    }
    function updateCharacterField(id, field, value) {
        const column = { name: "name", role: "role", tags: "tags_text",
            identity: "identity_text", appearance: "appearance", physique: "physique",
            personality: "personality", habits: "habits", speech: "speech",
            background: "background", ability: "ability" }[field]
        if (!column || (column === "name" && !String(value).trim())) return false
        return !!write(() => EntityAPI.update("personas", id, { [column]: value },
            { project_id: UiState.currentProjectId }), qsTr("保存人物失败"))
    }
    function updateLoreField(id, field, value) {
        const column = { name: "name", category: "category", initialState: "initial_state",
            description: "description", rule: "rule_text", limits: "limits_text",
            examples: "examples", authorNotes: "author_notes" }[field]
        if (!column || (column === "name" && !String(value).trim())) return false
        return !!write(() => EntityAPI.update("lore_entries", id, { [column]: value },
            { project_id: UiState.currentProjectId }), qsTr("保存设定失败"))
    }
    function createCharacter(draft) {
        const name = String(draft.name || "").trim()
        if (!name) {
            storySaveError = qsTr("姓名不能为空")
            UiState.notifyUser(storySaveError)
            return ""
        }
        const created = write(() => EntityAPI.create("personas", {
            profile_kind: "character", name: name, role: draft.role || "",
            tags_text: draft.tags || "", identity_text: draft.identity || "",
            appearance: draft.appearance || "", physique: draft.physique || "",
            personality: draft.personality || "", habits: draft.habits || "",
            speech: draft.speech || "", background: draft.background || "",
            ability: draft.ability || ""
        }, { project_id: UiState.currentProjectId }), qsTr("新建人物失败"))
        if (!created?.id) return ""
        reloadStory()
        UiState.selectedCharacterId = created.id
        return created.id
    }
    function createLore(draft) {
        const name = String(draft.name || "").trim()
        if (!name) {
            storySaveError = qsTr("设定名称不能为空")
            UiState.notifyUser(storySaveError)
            return ""
        }
        const created = write(() => EntityAPI.create("lore_entries", {
            name: name, category: draft.category || "",
            initial_state: draft.initialState || "", description: draft.description || "",
            rule_text: draft.rule || "", limits_text: draft.limits || "",
            examples: draft.examples || "", author_notes: draft.authorNotes || ""
        }, { project_id: UiState.currentProjectId }), qsTr("新建设定失败"))
        if (!created?.id) return ""
        reloadStory()
        selectedLoreId = created.id
        return created.id
    }
    function updateRelationField(id, field, value) {
        if (!["label", "direction", "note"].includes(field)) return false
        const old = relationRows.find(row => row.id === id)
        if (!old) return false
        return !!write(() => StoryAPI.updateRelation(Object.assign({}, old, { [field]: value })),
            qsTr("保存关系失败"))
    }
    Connections {
        target: DataChanges
        function onChanged(entityKey, scope) {
            if (scope?.project_id && scope.project_id !== UiState.currentProjectId) return
            if (["personas", "lore_entries", "story_relations"].includes(entityKey)) root.reloadStory()
            else if (["story_events", "change_proposals"].includes(entityKey)) root.reloadTimeline()
            else if (["chapters", "volumes"].includes(entityKey)) root.reloadChapters()
        }
    }
    Connections {
        target: UiState
        function onCurrentProjectIdChanged() { root.reload() }
    }
    property bool workspaceActive: false
    property bool prewarmEnabled: false
    readonly property bool prewarmComplete: characterLoader.status === Loader.Ready
        && loreLoader.status === Loader.Ready && relationshipLoader.status === Loader.Ready
    readonly property bool prewarmFailed: characterLoader.status === Loader.Error
        || loreLoader.status === Loader.Error || relationshipLoader.status === Loader.Error
    onPrewarmEnabledChanged: {
        if (prewarmEnabled && !prewarmComplete && !prewarmFailed)
            tabPrewarmTimer.restart()
        else tabPrewarmTimer.stop()
    }
    onWorkspaceActiveChanged: {
        if (workspaceActive && UiState.currentModule === UiState.settingModule)
            loaderForTab(currentTab).active = true
    }
    property int currentTab: UiState.currentProjectId === "p-demo"
                             ? UiState.settingCharacters : UiState.settingLore
    property int characterView: SettingsCharacterPane.Initial
    property int loreView: SettingsLorePane.Initial
    property string graphFocusKey: ""
    property string selectedLoreId: "s1"
    function loaderForTab(tab: int): Loader {
        switch (tab) {
        case UiState.settingCharacters: return characterLoader;
        case UiState.settingRelationships: return relationshipLoader;
        default: return loreLoader;
        }
    }
    function syncSettingContext(): void {
        if (UiState.currentModule === UiState.settingModule)
            UiState.setSettingContext(currentTab, selectedLoreId)
    }
    function showCharacterProgression(id: string): void {
        UiState.selectedCharacterId = id;
        characterView = SettingsCharacterPane.Progression;
        currentTab = UiState.settingCharacters;
    }
    function openRelationshipGraph(type, id) {
        graphFocusKey = type + ":" + id
        currentTab = UiState.settingRelationships
    }
    onCurrentTabChanged: {
        if (workspaceActive && UiState.currentModule === UiState.settingModule)
            loaderForTab(currentTab).active = true;
        syncSettingContext();
        if (prewarmEnabled) tabPrewarmTimer.restart()
    }
    onSelectedLoreIdChanged: {
        if (loreLoader.item && loreLoader.item.selectedLoreId !== selectedLoreId)
            loreLoader.item.selectedLoreId = selectedLoreId
        syncSettingContext()
    }
    Component.onCompleted: {
        reload()
        if (workspaceActive && UiState.currentModule === UiState.settingModule)
            loaderForTab(currentTab).active = true;
        syncSettingContext()
        if (prewarmEnabled) tabPrewarmTimer.restart()
    }

    Timer {
        id: tabPrewarmTimer
        interval: 320
        repeat: true
        onTriggered: {
            if (!root.workspaceActive || !root.prewarmEnabled || root.prewarmFailed) {
                stop()
                return
            }
            const current = root.loaderForTab(root.currentTab)
            if (UiState.currentModule === UiState.settingModule
                    && current.status !== Loader.Ready) return
            for (const loader of [characterLoader, loreLoader, relationshipLoader]) {
                if (!loader.active) {
                    loader.active = true
                    return
                }
                if (loader.status !== Loader.Ready) return
            }
            stop()
        }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: AppTheme.spacingMd

        PageHeader {
            Layout.alignment: Qt.AlignTop
            eyebrow: qsTr("WORKFLOW / 02")
            title: qsTr("设定")
            description: qsTr("人物与世界保留起点资料；确认事件驱动进程，关系历史在网络中查看。")
            Layout.fillWidth: true
        }

        RowLayout {
            visible: root.loadError !== "" || root.storySaveError !== ""
            Layout.fillWidth: true
            Text { Layout.fillWidth: true; text: root.storySaveError || root.loadError;
                color: AppTheme.errorColor; wrapMode: Text.Wrap }
            DK.Button { text: qsTr("重试"); onClicked: root.reload() }
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: 50
            spacing: 6
            DK.Button {
                objectName: "settingsLoreTab"
                iconName: "globe"
                text: qsTr("世界设定 %1").arg(root.loreCount)
                primary: root.currentTab === UiState.settingLore
                onClicked: root.currentTab = UiState.settingLore
            }
            DK.Button {
                objectName: "settingsCharacterTab"
                iconName: "contact"
                text: qsTr("人物卡 %1").arg(root.characterCount)
                primary: root.currentTab === UiState.settingCharacters
                onClicked: root.currentTab = UiState.settingCharacters
            }
            DK.Button {
                objectName: "relationshipGraphTab"
                iconName: "iOT"
                text: qsTr("关系图 %1").arg(root.relationTypes().length)
                primary: root.currentTab === UiState.settingRelationships
                onClicked: root.currentTab = UiState.settingRelationships
            }
            Item {
                Layout.fillWidth: true
            }
        }
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 1
            Layout.bottomMargin: AppTheme.spacingMd
            color: AppTheme.outlineVariant
        }

        Loader {
            id: loreLoader
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: root.currentTab === UiState.settingLore && status === Loader.Ready
            asynchronous: true
            active: false
            sourceComponent: Component {
                SettingsLorePane {
                    pageModel: root
                    selectedLoreId: root.selectedLoreId
                    viewIndex: root.loreView
                    onViewRequested: view => root.loreView = view
                    onRelationshipRequested: id => root.openRelationshipGraph("lore", id)
                    onSelectedLoreIdChanged: root.selectedLoreId = selectedLoreId
                }
            }
        }

        Loader {
            id: characterLoader
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: root.currentTab === UiState.settingCharacters && status === Loader.Ready
            asynchronous: true
            active: false
            sourceComponent: Component {
                SettingsCharacterPane {
                    pageModel: root
                    viewIndex: root.characterView
                    onViewRequested: view => root.characterView = view
                    onRelationshipRequested: id => root.openRelationshipGraph("character", id)
                }
            }
        }

        Loader {
            id: relationshipLoader
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: root.currentTab === UiState.settingRelationships && status === Loader.Ready
            asynchronous: true
            active: false
            sourceComponent: Component {
                SettingsRelationshipGraph {
                    pageModel: root
                    focusKey: root.graphFocusKey
                    onCharacterRequested: id => {
                        root.currentTab = UiState.settingCharacters
                        UiState.selectedCharacterId = id
                    }
                    onLoreRequested: id => {
                        root.currentTab = UiState.settingLore
                        root.selectedLoreId = id
                    }
                }
            }
        }
        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: (root.currentTab === UiState.settingCharacters
                      && characterLoader.status !== Loader.Ready)
                     || (root.currentTab === UiState.settingLore && loreLoader.status !== Loader.Ready)
                     || (root.currentTab === UiState.settingRelationships
                         && relationshipLoader.status !== Loader.Ready)
            Text {
                anchors.centerIn: parent
                text: qsTr("正在打开设定…")
                color: AppTheme.textTertiary
                font.pixelSize: AppTheme.fontSizeBody
            }
        }
    }
    Connections {
        target: UiState
        function onCurrentModuleChanged(): void {
            if (root.workspaceActive
                    && UiState.currentModule === UiState.settingModule)
                root.loaderForTab(root.currentTab).active = true
            root.syncSettingContext()
        }
        function onFormCompleted(kind: string, createdId: string): void {
            if (kind === "lore") {
                root.currentTab = UiState.settingLore;
                root.loreView = SettingsLorePane.Initial;
                if (loreLoader.item) loreLoader.item.worldFilter = "全部";
                root.selectedLoreId = createdId;
            } else if (kind === "character") {
                root.currentTab = UiState.settingCharacters;
                root.characterView = SettingsCharacterPane.Initial;
            }
        }
        function onCurrentProjectIdChanged(): void {
            if (!root.loreById(root.selectedLoreId).id)
                root.selectedLoreId = root.loreCount ? root.loreAt(0).id : "";
            root.syncSettingContext();
        }
    }
}
