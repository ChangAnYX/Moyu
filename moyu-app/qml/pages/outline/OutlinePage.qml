pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import MoyuApp
import DesignKit as DK
import "../../api/Utils.js" as ApiUtils
import "../../presentation/StoryLists.js" as StoryLists

Item {
    id: root
    objectName: "outlinePage"
    enum Tier { Master, Volume, Chapter }
    property int tier: OutlinePage.Chapter
    property string selectedVolumeId: ""
    property var projectRow: ({})
    property var volumeRows: []
    property var chapterRows: []
    property var sceneRows: []
    property var beatRows: []
    property var interactionRows: []
    property var chapterCastRows: []
    property var sceneCastRows: []
    property var interactionRelationRows: []
    property var personaRows: []
    property var loreRows: []
    property var relationRows: []
    property var proposalRows: []
    property var eventRows: []
    property string projectLoadError: ""
    property string writingLoadError: ""
    property string storyLoadError: ""
    property string timelineLoadError: ""
    property string saveError: ""
    readonly property string loadError: [projectLoadError, writingLoadError,
        storyLoadError, timelineLoadError].filter(Boolean).join(" · ")
    readonly property string masterOutline: projectRow.master_outline || ""
    readonly property var selectedVolume: volumeById(selectedVolumeId)
    readonly property var selectedChapter: chapterById(UiState.selectedChapterId)

    function reloadProject() {
        if (!UiState.currentProjectId) return
        try {
            projectRow = EntityAPI.get("projects", UiState.currentProjectId)
            projectLoadError = ""
        } catch (error) { projectLoadError = ApiUtils.userMessage(error, qsTr("加载全文大纲失败")) }
    }
    function reloadWriting() {
        if (!UiState.currentProjectId) return
        const scope = { project_id: UiState.currentProjectId }
        const active = [{ field: "is_archive", op: "eq", value: false }]
        try {
            const volumes = EntityAPI.listAll("volumes", { scope: scope, filters: active,
                sort: [{ field: "sort_order", order: "asc" }] }).rows
            const chapters = EntityAPI.listAll("chapters", { scope: scope, filters: active,
                sort: [{ field: "sort_order", order: "asc" }] }).rows
            const scenes = EntityAPI.listAll("scenes", { scope: scope, filters: active,
                sort: [{ field: "sort_order", order: "asc" }] }).rows
            const beats = EntityAPI.listAll("scene_beats", { scope: scope, filters: active,
                sort: [{ field: "sort_order", order: "asc" }] }).rows
            const interactions = EntityAPI.listAll("scene_interactions", { scope: scope, filters: active,
                sort: [{ field: "sort_order", order: "asc" }] }).rows
            const links = WritingAPI.projectLinks(UiState.currentProjectId)
            volumeRows = volumes
            chapterRows = chapters
            sceneRows = scenes
            beatRows = beats
            interactionRows = interactions
            chapterCastRows = links.chapterCast || []
            sceneCastRows = links.sceneCast || []
            interactionRelationRows = links.interactionRelations || []
            if (!volumes.some(row => row.id === selectedVolumeId))
                selectedVolumeId = volumes[0]?.id || ""
            if (!chapters.some(row => row.id === UiState.selectedChapterId))
                UiState.selectedChapterId = chapters[0]?.id || ""
            writingLoadError = ""
        } catch (error) { writingLoadError = ApiUtils.userMessage(error, qsTr("加载大纲失败")) }
    }
    function reloadStory() {
        if (!UiState.currentProjectId) return
        const scope = { project_id: UiState.currentProjectId }
        const active = [{ field: "is_archive", op: "eq", value: false }]
        try {
            const people = EntityAPI.listAll("personas", { scope: scope, filters: active }).rows
            const lore = EntityAPI.listAll("lore_entries", { scope: scope, filters: active }).rows
            const relations = EntityAPI.listAll("story_relations", { scope: scope, filters: active }).rows
            personaRows = people
            loreRows = lore
            relationRows = relations
            storyLoadError = ""
        } catch (error) { storyLoadError = ApiUtils.userMessage(error, qsTr("加载大纲引用失败")) }
    }
    function reloadTimeline() {
        if (!UiState.currentProjectId) return
        try {
            const proposals = EntityAPI.listAll("change_proposals", {
                scope: { project_id: UiState.currentProjectId },
                sort: [{ field: "created_at_ms", order: "asc" }]
            }).rows.map(row => TimelineAPI.proposal(row))
            const events = TimelineAPI.eventsWithEffects(UiState.currentProjectId)
                .map(row => Object.assign({}, row, {
                    chapterNumber: chapterById(row.chapter_id).number || 0
                }))
            proposalRows = proposals
            eventRows = events
            timelineLoadError = ""
        } catch (error) { timelineLoadError = ApiUtils.userMessage(error, qsTr("加载事件失败")) }
    }
    function reload() {
        reloadProject()
        reloadWriting()
        reloadStory()
        reloadTimeline()
    }
    function write(action, fallback) {
        try {
            const result = action()
            saveError = ""
            return result
        } catch (error) {
            saveError = ApiUtils.userMessage(error, fallback)
            UiState.notifyUser(saveError)
            return null
        }
    }
    function setProjectField(field, value) {
        if (field !== "master_outline") return false
        return !!write(() => EntityAPI.update("projects", UiState.currentProjectId,
            { master_outline: value }), qsTr("保存全文大纲失败"))
    }
    function volumes() {
        return volumeRows.map(row => ({ itemId: row.id, title: row.title,
            body: row.outline_text || "", record: row }))
    }
    function volumeAt(index) { return volumeById(volumeRows[index]?.id || "") }
    function volumeById(id) {
        const row = volumeRows.find(item => item.id === id)
        return row ? Object.assign({}, row, { body: row.outline_text || "" }) : ({})
    }
    function orderedChapters() {
        const ranks = new Map(volumeRows.map((row, index) => [row.id, index]))
        return chapterRows.slice().sort((a, b) =>
            (ranks.get(a.volume_id) ?? 999999) - (ranks.get(b.volume_id) ?? 999999)
            || a.sort_order - b.sort_order || a.id.localeCompare(b.id))
    }
    function chapterById(id) {
        const row = chapterRows.find(item => item.id === id)
        if (!row) return ({})
        const number = orderedChapters().findIndex(item => item.id === id) + 1
        const castIds = chapterCastRows.filter(link => link.chapter_id === id).map(link => link.persona_id)
        return Object.assign({}, row, { number: number, volumeId: row.volume_id,
            beats: row.beats_text, castIds: castIds,
            cast: castIds.map(personaId => characterById(personaId).title || personaId).join("、") })
    }
    function chapters() {
        return orderedChapters().map(row => {
            const record = chapterById(row.id)
            const volumeTitle = volumeById(row.volume_id).title || ""
            return { itemId: row.id, title: row.title, volume: volumeTitle,
                subtitle: volumeTitle, status: row.status_code || qsTr("草稿"),
                number: record.number, record: record }
        })
    }
    function scenesForChapter(chapterId) {
        return sceneRows.filter(row => row.chapter_id === chapterId).map(row =>
            Object.assign({}, row, {
                castIds: sceneCastRows.filter(link => link.scene_id === row.id).map(link => link.persona_id),
                beats: beatRows.filter(beat => beat.scene_id === row.id),
                interactions: interactionRows.filter(item => item.scene_id === row.id).map(item =>
                    Object.assign({}, item, { relationIds: interactionRelationRows
                        .filter(link => link.interaction_id === item.id).map(link => link.relation_id) }))
            }))
    }
    function sceneCastChoices(chapterId, sceneId) {
        if (!sceneRows.some(row => row.id === sceneId && row.chapter_id === chapterId)) return []
        return personaRows.map(row => ({ id: row.id, title: row.name, type: row.profile_kind }))
    }
    function storyNodes() { return StoryLists.storyNodes(personaRows, loreRows) }
    function relationTypes() { return StoryLists.relationTypes(relationRows, personaRows, loreRows) }
    function importantItems() { return [] }
    function characterById(id) { return StoryLists.characterRecord(personaRows, id) }
    function loreById(id) { return StoryLists.loreRecord(loreRows, id) }
    function changeProposals(chapterId) {
        return proposalRows.filter(row => !chapterId || row.chapter_id === chapterId)
    }
    function storyEvents(type, targetId) {
        if (!type) return eventRows
        return eventRows.filter(event => (event.effects || []).some(effect =>
            effect.type === type && (!targetId || effect.targetId === targetId)))
    }
    function addScene(chapterId) {
        if (!chapterRows.some(row => row.id === chapterId)) return ""
        return write(() => WritingAPI.createScene(chapterId, qsTr("新场景")),
            qsTr("添加场景失败"))?.id || ""
    }
    function addBeat(chapterId, sceneId) {
        if (!sceneRows.some(row => row.id === sceneId && row.chapter_id === chapterId)) return ""
        return write(() => WritingAPI.createBeat(sceneId, ""), qsTr("添加节拍失败"))?.id || ""
    }
    function addInteraction(chapterId, sceneId) {
        if (!sceneRows.some(row => row.id === sceneId && row.chapter_id === chapterId)) return ""
        return write(() => WritingAPI.createInteraction(sceneId, ""), qsTr("添加互动失败"))?.id || ""
    }
    function removeScene(chapterId, sceneId) {
        if (!sceneRows.some(row => row.id === sceneId && row.chapter_id === chapterId)) return false
        return !!write(() => WritingAPI.deleteScene(sceneId), qsTr("移除场景失败"))
    }
    function removeBeat(chapterId, sceneId, beatId) {
        if (!beatRows.some(row => row.id === beatId && row.scene_id === sceneId
                               && row.chapter_id === chapterId)) return false
        return !!write(() => WritingAPI.deleteBeat(beatId), qsTr("移除节拍失败"))
    }
    function removeInteraction(chapterId, sceneId, id) {
        if (!interactionRows.some(row => row.id === id && row.scene_id === sceneId
                                      && row.chapter_id === chapterId)) return false
        return !!write(() => WritingAPI.deleteInteraction(id), qsTr("移除互动失败"))
    }
    function updateVolumeField(id, field, value) {
        const column = { title: "title", body: "outline_text" }[field]
        if (!column || (column === "title" && !String(value).trim())) return false
        return !!write(() => EntityAPI.update("volumes", id, { [column]: value },
            { project_id: UiState.currentProjectId }), qsTr("保存卷失败"))
    }
    function updateChapterField(field, value) {
        if (!UiState.selectedChapterId) return false
        const column = { title: "title", summary: "summary", body: "body",
            beats: "beats_text", emotion: "emotion", dialogue: "dialogue",
            focus: "focus", status_code: "status_code" }[field]
        if (!column || (column === "title" && !String(value).trim())) return false
        return !!write(() => EntityAPI.update("chapters", UiState.selectedChapterId,
            { [column]: value }, { project_id: UiState.currentProjectId }), qsTr("保存章节失败"))
    }
    function updateSceneField(chapterId, sceneId, field, value) {
        if (!sceneRows.some(row => row.id === sceneId && row.chapter_id === chapterId)) return false
        if (!["title", "summary", "goal", "conflict", "outcome", "author_notes",
              "emotion", "dialogue", "focus"].includes(field)
                || (field === "title" && !String(value).trim())) return false
        return !!write(() => EntityAPI.update("scenes", sceneId, { [field]: value },
            { project_id: UiState.currentProjectId }), qsTr("保存场景失败"))
    }
    function updateBeat(chapterId, sceneId, id, text) {
        if (!beatRows.some(row => row.id === id && row.scene_id === sceneId
                               && row.chapter_id === chapterId)) return false
        return !!write(() => EntityAPI.update("scene_beats", id, { text: text },
            { project_id: UiState.currentProjectId }), qsTr("保存节拍失败"))
    }
    function updateInteraction(chapterId, sceneId, id, summary) {
        if (!interactionRows.some(row => row.id === id && row.scene_id === sceneId
                                      && row.chapter_id === chapterId)) return false
        return !!write(() => EntityAPI.update("scene_interactions", id, { summary: summary },
            { project_id: UiState.currentProjectId }), qsTr("保存互动失败"))
    }
    function toggleSceneCast(chapterId, sceneId, personaId, checked) {
        if (!sceneRows.some(row => row.id === sceneId && row.chapter_id === chapterId)
                || !personaRows.some(row => row.id === personaId)) return false
        const ids = sceneCastRows.filter(row => row.scene_id === sceneId)
            .map(row => row.persona_id).filter(id => id !== personaId)
        if (checked) ids.push(personaId)
        return !!write(() => WritingAPI.setSceneCast(sceneId, ids), qsTr("保存场景人物失败"))
    }
    function toggleInteractionRelation(chapterId, sceneId, interactionId, relationId, checked) {
        if (!interactionRows.some(row => row.id === interactionId && row.scene_id === sceneId
                                         && row.chapter_id === chapterId)
                || !relationRows.some(row => row.id === relationId)) return false
        const ids = interactionRelationRows.filter(row => row.interaction_id === interactionId)
            .map(row => row.relation_id).filter(id => id !== relationId)
        if (checked) ids.push(relationId)
        return !!write(() => WritingAPI.setInteractionRelations(interactionId, ids),
            qsTr("保存互动关系失败"))
    }
    function requestMoveBeat(chapterId, sceneId, beatId, direction) {
        const ids = beatRows.filter(row => row.scene_id === sceneId
            && row.chapter_id === chapterId).sort((a, b) => a.sort_order - b.sort_order).map(row => row.id)
        const index = ids.indexOf(beatId)
        if (index < 0 || index + direction < 0 || index + direction >= ids.length) return false
        ;[ids[index], ids[index + direction]] = [ids[index + direction], ids[index]]
        return !!write(() => WritingAPI.reorderBeats(sceneId, ids), qsTr("调整节拍顺序失败"))
    }
    function moveChapter(chapterId, volumeId, anchorId, after) {
        if (!chapterRows.some(row => row.id === chapterId)
                || !volumeRows.some(row => row.id === volumeId)) return false
        const next = orderedChapters().filter(row => row.id !== chapterId)
        const source = chapterRows.find(row => row.id === chapterId)
        const anchor = next.findIndex(row => row.id === anchorId)
        const firstInVolume = next.findIndex(row => row.volume_id === volumeId)
        const insertion = anchor >= 0 ? anchor + (after ? 1 : 0)
            : firstInVolume >= 0 ? firstInVolume : next.length
        next.splice(insertion, 0, Object.assign({}, source, { volume_id: volumeId }))
        return !!write(() => WritingAPI.applyChapterOrder(UiState.currentProjectId,
            next.map(row => ({ chapter_id: row.id, volume_id: row.volume_id }))),
            qsTr("移动章节失败"))
    }
    function effectChange(effect, beforeEvents, afterEvents) {
        let target = ({})
        let before = ""
        let after = ""
        if (["character", "knowledge", "death"].includes(effect.type)) {
            target = characterById(effect.targetId)
            const person = personaRows.find(row => row.id === effect.targetId) || ({})
            const prior = StoryTimeline.characterState(person, beforeEvents, { chapterId: "__latest__" })
            const next = StoryTimeline.characterState(person, afterEvents, { chapterId: "__latest__" })
            const field = effect.type === "character" ? effect.field
                : effect.type === "death" ? "lifeStatus"
                : effect.observerId === "reader" ? "readerKnowledge" : "knowledgeByChar"
            before = field === "knowledgeByChar" ? prior.knowledgeByChar?.[effect.observerId] : prior[field]
            after = field === "knowledgeByChar" ? next.knowledgeByChar?.[effect.observerId] : next[field]
        } else if (effect.type === "lore") {
            target = loreById(effect.targetId)
            const lore = loreRows.find(row => row.id === effect.targetId) || ({})
            before = StoryTimeline.loreState(lore, beforeEvents, { chapterId: "__latest__" })[effect.field]
            after = StoryTimeline.loreState(lore, afterEvents, { chapterId: "__latest__" })[effect.field]
        } else if (effect.type === "relation") {
            target = relationRows.find(row => row.id === effect.targetId) || ({})
            const prior = StoryTimeline.relationState(target, beforeEvents, { chapterId: "__latest__" })
            const next = StoryTimeline.relationState(target, afterEvents, { chapterId: "__latest__" })
            before = prior.active ? prior.state : qsTr("未建立")
            after = next.active ? next.state : qsTr("已结束")
        }
        return { label: (target.title || target.label || effect.targetId) + " · "
                + (effect.field || effect.type), before: String(before ?? ""), after: String(after ?? "") }
    }
    function eventChanges(chapterId, eventId) {
        const index = eventRows.findIndex(row => row.id === eventId && row.chapter_id === chapterId)
        return index < 0 ? [] : eventRows[index].effects.map(effect =>
            effectChange(effect, eventRows.slice(0, index), eventRows.slice(0, index + 1)))
    }
    function previewChange(chapterId, draft) {
        if (!chapterRows.some(row => row.id === chapterId) || !(draft.title || "").trim())
            return { valid: false, error: qsTr("请先填写事件名称") }
        if (draft.sceneId && !sceneRows.some(row => row.id === draft.sceneId
                && row.chapter_id === chapterId))
            return { valid: false, error: qsTr("场景与章节不一致") }
        if (draft.beatId && !beatRows.some(row => row.id === draft.beatId
                && row.scene_id === draft.sceneId))
            return { valid: false, error: qsTr("节拍与场景不一致") }
        const encoded = TimelineAPI.encodeEffects(draft.effects)
        if (encoded.some(row => !row.target_id))
            return { valid: false, error: qsTr("请选择每项影响的对象") }
        if ((draft.effects || []).some(effect => effect.type === "knowledge"
                && effect.observerId !== "reader"
                && !personaRows.some(row => row.id === effect.observerId)))
            return { valid: false, error: qsTr("认知变化的观察者不属于当前项目") }
        const order = orderedChapters().map(row => row.id)
        const chapterIndex = order.indexOf(chapterId)
        const beforeEvents = eventRows.filter(event => order.indexOf(event.chapter_id) <= chapterIndex)
        const projected = { id: "__preview__", chapter_id: chapterId,
            title: draft.title, effects: TimelineAPI.decodeEffects(encoded) }
        return { valid: true, changes: projected.effects.map(effect =>
            effectChange(effect, beforeEvents, beforeEvents.concat([projected]))) }
    }
    function saveChangeProposal(chapterId, draft) {
        if (!chapterRows.some(row => row.id === chapterId)) return ""
        const row = write(() => draft.proposalId
            ? TimelineAPI.updateProposal(draft.proposalId, chapterId, draft)
            : TimelineAPI.createProposal(chapterId, draft), qsTr("保存候选失败"))
        return row?.id || ""
    }
    function confirmChange(chapterId, draft) {
        const review = previewChange(chapterId, draft)
        if (!review.valid) { saveError = review.error; UiState.notifyUser(review.error); return false }
        return !!write(() => draft.proposalId
            ? TimelineAPI.confirmProposal(draft.proposalId, draft)
            : TimelineAPI.createEvent(chapterId, draft), qsTr("确认事件失败"))
    }
    function moveEvent(chapterId, eventId, direction) {
        const ids = eventRows.filter(row => row.chapter_id === chapterId)
            .sort((a, b) => a.event_order - b.event_order).map(row => row.id)
        const index = ids.indexOf(eventId)
        if (index < 0 || index + direction < 0 || index + direction >= ids.length) return false
        ;[ids[index], ids[index + direction]] = [ids[index + direction], ids[index]]
        return !!write(() => TimelineAPI.reorderEvents(chapterId, ids), qsTr("调整事件顺序失败"))
    }
    function revokeEvent(chapterId, eventId) {
        if (!eventRows.some(row => row.id === eventId && row.chapter_id === chapterId)) return false
        return !!write(() => TimelineAPI.setEventArchived(eventId, true), qsTr("撤销事件失败"))
    }
    function discardProposal(chapterId, id) {
        if (!proposalRows.some(row => row.id === id && row.chapter_id === chapterId)) return false
        return !!write(() => TimelineAPI.deleteProposal(id), qsTr("删除候选失败"))
    }
    Component.onCompleted: reload()
    Connections {
        target: DataChanges
        function onChanged(entityKey, scope) {
            if (scope?.project_id && scope.project_id !== UiState.currentProjectId) return
            if (entityKey === "projects") root.reloadProject()
            else if (["volumes", "chapters", "scenes", "scene_beats", "scene_interactions"].includes(entityKey))
                root.reloadWriting()
            else if (["personas", "lore_entries", "story_relations"].includes(entityKey))
                root.reloadStory()
            else if (["change_proposals", "story_events"].includes(entityKey))
                root.reloadTimeline()
        }
    }
    Connections {
        target: UiState
        function onCurrentProjectIdChanged() { root.reload() }
    }
    function revealEvent(chapterId, eventId) {
        const chapter = chapterById(chapterId)
        if (!chapter.id) return false
        selectedVolumeId = chapter.volume_id
        tier = OutlinePage.Chapter
        UiState.selectedChapterId = chapterId
        chapterPane.revealEvent(eventId)
        return true
    }
    onSelectedVolumeIdChanged: {
        UiState.setOutlineContext(tier, selectedVolumeId);
    }
    onTierChanged: UiState.setOutlineContext(tier, selectedVolumeId)
    onVolumeRowsChanged: UiState.setOutlineContext(tier, selectedVolumeId)

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: AppTheme.pageMargin
        spacing: AppTheme.pageSpacing

        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: AppTheme.pageHeaderHeight
            PageHeader {
                Layout.fillHeight: true
                Layout.alignment: Qt.AlignTop
                eyebrow: "WORKFLOW / 03"
                title: "大纲"
                description: "全文定方向，卷承接阶段，章节大纲驱动正文创建与排序。"
            }
            Item {
                Layout.fillWidth: true
            }
        }

        DK.SegmentedControl {
            Layout.fillWidth: true
            Layout.preferredHeight: 40
            tabHeight: 36
            minimumTabWidth: 70
            model: [qsTr("全文大纲"), qsTr("卷大纲"), qsTr("章节大纲")]
            currentIndex: root.tier
            onActivated: index => root.tier = index
        }

        RowLayout {
            visible: root.loadError !== "" || root.saveError !== ""
            Layout.fillWidth: true
            Text { Layout.fillWidth: true; text: root.saveError || root.loadError;
                color: AppTheme.dangerText; wrapMode: Text.Wrap }
            DK.Button { visible: root.loadError !== ""; text: qsTr("重试"); onClicked: root.reload() }
        }

        OutlineMasterPane {
            pageModel: root
            visible: root.tier === OutlinePage.Master
        }

        OutlineVolumePane {
            pageModel: root
            visible: root.tier === OutlinePage.Volume
            selectedVolumeId: root.selectedVolumeId
            selectedVolume: root.selectedVolume
            onSelectedVolumeRequested: id => root.selectedVolumeId = id
            onChapterEditRequested: root.tier = OutlinePage.Chapter
        }

        OutlineChapterPane {
            id: chapterPane
            pageModel: root
            visible: root.tier === OutlinePage.Chapter
            selectedVolumeId: root.selectedVolumeId
            selectedChapter: root.selectedChapter
        }
    }
    Connections {
        target: UiState
        function onFormCompleted(kind: string, createdId: string): void {
            if (kind === "volume") root.selectedVolumeId = createdId;
            if (kind === "chapter") root.tier = OutlinePage.Chapter;
        }
        function onCurrentProjectIdChanged(): void {
            if (!root.volumeById(root.selectedVolumeId).id)
                root.selectedVolumeId = root.volumeAt(0).id || "";
            UiState.setOutlineContext(root.tier, root.selectedVolumeId)
        }
    }
}

