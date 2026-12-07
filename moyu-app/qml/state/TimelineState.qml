import QtQuick
import "../api/Utils.js" as ApiUtils

QtObject {
    id: root
    required property var app

    readonly property string proposalEntityKey: "change_proposals"

    property var proposalRows: []

    property var eventRows: []

    property string timelineLoadError: ""

    property string timelineSaveError: ""
    property int revision: 0

    function timelineError(error, fallback, notify) {
        console.warn("Timeline request failed:", error.code, error.message)
        const message = ApiUtils.userMessage(error, fallback, {
            400: qsTr("事件内容无效或引用了其他项目的对象"),
            404: qsTr("事件已不存在，请刷新后重试"),
            500: qsTr("时间线数据暂时无法访问")
        })
        if (notify !== false) app.toastRequested(message)
        return message
    }

    function reloadTimeline() {
        if (!app.currentProjectId) {
            proposalRows = []; eventRows = []
            timelineLoadError = ""
            revision++
            return true
        }
        try {
            const proposals = EntityAPI.listAll(proposalEntityKey, {
                scope: { project_id: app.currentProjectId },
                sort: [{ field: "created_at_ms", order: "asc" }]
            }).rows.map(row => TimelineAPI.proposal(row))
            const events = TimelineAPI.eventsWithEffects(app.currentProjectId)
                .map(row => Object.assign({}, row, {
                    chapterNumber: app.writing.chapterById(row.chapter_id).number || 0
                }))
            proposalRows = proposals
            eventRows = events
            timelineLoadError = ""
            timelineSaveError = ""
            revision++
            return true
        } catch (error) {
            proposalRows = []; eventRows = []
            timelineLoadError = timelineError(error, qsTr("加载时间线失败"))
            revision++
            return false
        }
    }

    function changeProposals(chapterId) {
        return proposalRows.filter(row => !chapterId || row.chapter_id === chapterId)
    }

    function storyEvents(type, targetId) {
        if (!type) return eventRows
        return eventRows.filter(event => (event.effects || []).some(effect =>
            effect.type === type && (!targetId || effect.targetId === targetId)))
    }

    function effectChange(effect, beforeEvents, afterEvents) {
        let target = ({})
        let before = ""
        let after = ""
        if (["character", "knowledge", "death"].includes(effect.type)) {
            target = app.story.characterById(effect.targetId)
            const person = app.story.personaRows.find(row => row.id === effect.targetId) || ({})
            const prior = StoryTimeline.characterState(person, beforeEvents, { chapterId: "__latest__" })
            const next = StoryTimeline.characterState(person, afterEvents, { chapterId: "__latest__" })
            const field = effect.type === "character" ? effect.field
                : effect.type === "death" ? "lifeStatus"
                : effect.observerId === "reader" ? "readerKnowledge" : "knowledgeByChar"
            before = field === "knowledgeByChar" ? prior.knowledgeByChar?.[effect.observerId] : prior[field]
            after = field === "knowledgeByChar" ? next.knowledgeByChar?.[effect.observerId] : next[field]
        } else if (effect.type === "lore") {
            target = app.story.loreById(effect.targetId)
            const lore = app.story.loreRows.find(row => row.id === effect.targetId) || ({})
            before = StoryTimeline.loreState(lore, beforeEvents,
                { chapterId: "__latest__" })[effect.field]
            after = StoryTimeline.loreState(lore, afterEvents,
                { chapterId: "__latest__" })[effect.field]
        } else if (effect.type === "relation") {
            target = app.story.relationRows.find(row => row.id === effect.targetId) || ({})
            const prior = StoryTimeline.relationState(target, beforeEvents,
                { chapterId: "__latest__" })
            const next = StoryTimeline.relationState(target, afterEvents,
                { chapterId: "__latest__" })
            before = prior.active ? prior.state : qsTr("未建立")
            after = next.active ? next.state : qsTr("已结束")
        }
        return { label: (target.title || target.label || effect.targetId) + " · "
                        + (effect.field || effect.type),
                 before: String(before ?? ""), after: String(after ?? "") }
    }

    function eventChanges(chapterId, eventId) {
        const index = eventRows.findIndex(row => row.id === eventId
                                          && row.chapter_id === chapterId)
        return index < 0 ? [] : eventRows[index].effects.map(effect =>
            effectChange(effect, eventRows.slice(0, index), eventRows.slice(0, index + 1)))
    }

    function saveChangeProposal(chapterId, draft) {
        if (!app.writing.chapterRows.some(row => row.id === chapterId)) return ""
        try {
            const row = draft.proposalId
                ? TimelineAPI.updateProposal(draft.proposalId, chapterId, draft)
                : TimelineAPI.createProposal(chapterId, draft)
            if (!reloadTimeline()) return ""
            timelineSaveError = ""
            return row.id
        } catch (error) {
            timelineSaveError = timelineError(error, qsTr("保存候选失败"))
            return ""
        }
    }

    function previewChange(chapterId, draft) {
        if (!app.writing.chapterRows.some(row => row.id === chapterId)
                || !(draft.title || "").trim())
            return { valid: false, error: qsTr("请先填写事件名称") }
        if (draft.sceneId && !app.writing.sceneRows.some(row => row.id === draft.sceneId
                && row.chapter_id === chapterId))
            return { valid: false, error: qsTr("场景与章节不一致") }
        if (draft.beatId && !app.writing.beatRows.some(row => row.id === draft.beatId
                && row.scene_id === draft.sceneId))
            return { valid: false, error: qsTr("节拍与场景不一致") }
        const encoded = TimelineAPI.encodeEffects(draft.effects)
        if (encoded.some(row => !row.target_id))
            return { valid: false, error: qsTr("请选择每项影响的对象") }
        if ((draft.effects || []).some(effect => effect.type === "knowledge"
                && effect.observerId !== "reader"
                && !app.story.personaRows.some(row => row.id === effect.observerId)))
            return { valid: false, error: qsTr("认知变化的观察者不属于当前项目") }
        const order = app.writing.orderedChapters().map(row => row.id)
        const chapterIndex = order.indexOf(chapterId)
        const beforeEvents = eventRows.filter(event =>
            order.indexOf(event.chapter_id) <= chapterIndex)
        const projected = {
            id: "__preview__", chapter_id: chapterId,
            title: draft.title, effects: TimelineAPI.decodeEffects(encoded)
        }
        return { valid: true, changes: projected.effects.map(effect =>
            effectChange(effect, beforeEvents, beforeEvents.concat([projected]))) }
    }

    function confirmChange(chapterId, draft) {
        const review = previewChange(chapterId, draft)
        if (!review.valid) { timelineSaveError = review.error; app.toastRequested(review.error); return false }
        try {
            if (draft.proposalId)
                TimelineAPI.confirmProposal(draft.proposalId, draft)
            else TimelineAPI.createEvent(chapterId, draft)
            timelineSaveError = ""
            return reloadTimeline()
        } catch (error) {
            timelineSaveError = timelineError(error, qsTr("确认事件失败"))
            return false
        }
    }

    function moveEvent(chapterId, eventId, direction) {
        const ids = eventRows.filter(row => row.chapter_id === chapterId)
            .sort((a, b) => a.event_order - b.event_order).map(row => row.id)
        const index = ids.indexOf(eventId)
        if (index < 0 || index + direction < 0 || index + direction >= ids.length) return false
        ;[ids[index], ids[index + direction]] = [ids[index + direction], ids[index]]
        try {
            TimelineAPI.reorderEvents(chapterId, ids)
            return reloadTimeline()
        } catch (error) {
            timelineSaveError = timelineError(error, qsTr("调整事件顺序失败"))
            return false
        }
    }

    function revokeEvent(chapterId, eventId) {
        if (!eventRows.some(row => row.id === eventId && row.chapter_id === chapterId)) return false
        try {
            TimelineAPI.setEventArchived(eventId, true)
            return reloadTimeline()
        } catch (error) {
            timelineSaveError = timelineError(error, qsTr("撤销事件失败"))
            return false
        }
    }

    function discardProposal(chapterId, id) {
        if (!proposalRows.some(row => row.id === id && row.chapter_id === chapterId)) return false
        try {
            TimelineAPI.deleteProposal(id)
            return reloadTimeline()
        } catch (error) {
            timelineSaveError = timelineError(error, qsTr("删除候选失败"))
            return false
        }
    }
}
