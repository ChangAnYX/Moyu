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
    function createChapter(volumeId, title) {
        return write(WritingController.createChapter(volumeId, title), ["chapters"])
    }
    function createScene(chapterId, title) {
        return write(WritingController.createScene(chapterId, title), ["scenes"])
    }
    function createBeat(sceneId, text) {
        return write(WritingController.createBeat(sceneId, text), ["scene_beats"])
    }
    function createInteraction(sceneId, summary) {
        return write(WritingController.createInteraction(sceneId, summary), ["scene_interactions"])
    }
    function deleteChapter(id) { return write(WritingController.deleteChapter(id),
        ["chapters", "scenes", "scene_beats", "scene_interactions", "change_proposals",
         "story_events", "chapter_versions"]) }
    function deleteScene(id) { return write(WritingController.deleteScene(id),
        ["scenes", "scene_beats", "scene_interactions", "change_proposals", "story_events"]) }
    function deleteBeat(id) { return write(WritingController.deleteBeat(id), ["scene_beats"]) }
    function deleteInteraction(id) { return write(WritingController.deleteInteraction(id), ["scene_interactions"]) }
    function chapterCast(id) { return Utils.unwrap(WritingController.chapterCast(id)) }
    function sceneCast(id) { return Utils.unwrap(WritingController.sceneCast(id)) }
    function interactionRelations(id) {
        return Utils.unwrap(WritingController.interactionRelations(id))
    }
    function projectLinks(projectId) {
        return Utils.unwrap(WritingController.projectLinks(projectId))
    }
    function setChapterCast(id, personaIds) {
        return write(WritingController.setChapterCast(id, personaIds), ["chapters"])
    }
    function setSceneCast(id, personaIds) {
        return write(WritingController.setSceneCast(id, personaIds), ["scenes"])
    }
    function setInteractionRelations(id, relationIds) {
        return write(WritingController.setInteractionRelations(id, relationIds), ["scene_interactions"])
    }
    function moveChapter(id, volumeId, sortOrder) {
        return write(WritingController.moveChapter(id, volumeId, sortOrder), ["chapters"])
    }
    function reorderBeats(sceneId, beatIds) {
        return write(WritingController.reorderBeats(sceneId, beatIds), ["scene_beats"])
    }
    function applyChapterOrder(projectId, order) {
        return write(WritingController.applyChapterOrder(projectId, order), ["chapters"])
    }
}
