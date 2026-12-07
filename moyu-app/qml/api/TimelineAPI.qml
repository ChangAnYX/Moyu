pragma Singleton

import QtQml
import MoyuApp
import "Utils.js" as Utils

QtObject {
    function write(response, keys) {
        const result = Utils.unwrap(response)
        for (const key of keys)
            DataChanges.changed(key, { project_id: UiState.currentProjectId })
        return result
    }
    function encodeEffects(effects) {
        return (effects || []).map(effect => {
            const type = effect.type
            const targets = {
                character: effect.charId, knowledge: effect.subjectId,
                relation: effect.relationId, lore: effect.loreId,
                death: effect.charId
            }
            return { effect_type: type, target_id: targets[type] || "",
                     payload_json: JSON.stringify(effect) }
        })
    }
    function decodeEffects(effects) {
        return (effects || []).map(effect => {
            try {
                const payload = JSON.parse(effect.payload_json || "{}")
                return Object.assign({}, payload, { type: effect.effect_type,
                    targetId: effect.target_id, sortOrder: effect.sort_order })
            } catch (error) {
                throw Utils.apiError(500, "Invalid event effect data")
            }
        })
    }
    function proposal(row) {
        let effects
        try { effects = decodeEffects(JSON.parse(row.effects_json || "[]")) }
        catch (error) { throw Utils.apiError(500, "Invalid proposal effects") }
        return Object.assign({}, row, {
            chapterId: row.chapter_id, sceneId: row.scene_id || "",
            beatId: row.beat_id || "", effects: effects
        })
    }
    function event(row) {
        return Object.assign({}, row, {
            chapterId: row.chapter_id, sceneId: row.scene_id || "",
            beatId: row.beat_id || "", order: row.event_order,
            effects: decodeEffects(row.effects)
        })
    }
    function proposalFields(chapterId, draft) {
        return { chapter_id: chapterId, title: (draft.title || "").trim(),
                 note: draft.note || "", scene_id: draft.sceneId || null,
                 beat_id: draft.beatId || null,
                 effects_json: JSON.stringify(encodeEffects(draft.effects)) }
    }
    function createProposal(chapterId, draft) {
        return proposal(write(TimelineController.createProposal(
            proposalFields(chapterId, draft)), ["change_proposals"]))
    }
    function updateProposal(id, chapterId, draft) {
        const fields = proposalFields(chapterId, draft)
        delete fields.chapter_id
        return proposal(write(TimelineController.updateProposal(id, fields), ["change_proposals"]))
    }
    function deleteProposal(id) {
        return write(TimelineController.deleteProposal(id), ["change_proposals"])
    }
    function confirmProposal(id, draft) {
        if (!draft) return write(TimelineController.confirmProposal(id),
                                 ["change_proposals", "story_events"])
        return write(TimelineController.confirmProposal(id, {
            title: (draft.title || "").trim(), note: draft.note || "",
            scene_id: draft.sceneId || null, beat_id: draft.beatId || null
        }, encodeEffects(draft.effects)), ["change_proposals", "story_events"])
    }
    function createEvent(chapterId, draft) {
        return write(TimelineController.createEventWithEffects({
            chapter_id: chapterId, title: (draft.title || "").trim(),
            note: draft.note || "", scene_id: draft.sceneId || null,
            beat_id: draft.beatId || null
        }, encodeEffects(draft.effects)), ["story_events"])
    }
    function eventsWithEffects(projectId) {
        return Utils.unwrap(TimelineController.eventsWithEffects(projectId))
            .map(row => event(row))
    }
    function reorderEvents(chapterId, ids) {
        return write(TimelineController.reorderEvents(chapterId, ids), ["story_events"])
    }
    function setEventArchived(id, archived) {
        return write(TimelineController.setEventArchived(id, archived), ["story_events"])
    }
}
