pragma Singleton

import QtQml
import MoyuApp
import "Utils.js" as Utils

QtObject {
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
        return proposal(Utils.unwrap(TimelineController.createProposal(
            proposalFields(chapterId, draft))))
    }
    function updateProposal(id, chapterId, draft) {
        const fields = proposalFields(chapterId, draft)
        delete fields.chapter_id
        return proposal(Utils.unwrap(TimelineController.updateProposal(id, fields)))
    }
    function deleteProposal(id) {
        return Utils.unwrap(TimelineController.deleteProposal(id))
    }
    function confirmProposal(id, draft) {
        if (!draft) return Utils.unwrap(TimelineController.confirmProposal(id))
        return Utils.unwrap(TimelineController.confirmProposal(id, {
            title: (draft.title || "").trim(), note: draft.note || "",
            scene_id: draft.sceneId || null, beat_id: draft.beatId || null
        }, encodeEffects(draft.effects)))
    }
    function createEvent(chapterId, draft) {
        return Utils.unwrap(TimelineController.createEventWithEffects({
            chapter_id: chapterId, title: (draft.title || "").trim(),
            note: draft.note || "", scene_id: draft.sceneId || null,
            beat_id: draft.beatId || null
        }, encodeEffects(draft.effects)))
    }
    function eventsWithEffects(projectId) {
        return Utils.unwrap(TimelineController.eventsWithEffects(projectId))
            .map(row => event(row))
    }
    function reorderEvents(chapterId, ids) {
        return Utils.unwrap(TimelineController.reorderEvents(chapterId, ids))
    }
    function setEventArchived(id, archived) {
        return Utils.unwrap(TimelineController.setEventArchived(id, archived))
    }
}
