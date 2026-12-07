pragma Singleton

import QtQml
import MoyuApp
import "Utils.js" as Utils

QtObject {
    function createChapter(volumeId, title) {
        return Utils.unwrap(WritingController.createChapter(volumeId, title))
    }
    function createScene(chapterId, title) {
        return Utils.unwrap(WritingController.createScene(chapterId, title))
    }
    function createBeat(sceneId, text) {
        return Utils.unwrap(WritingController.createBeat(sceneId, text))
    }
    function createInteraction(sceneId, summary) {
        return Utils.unwrap(WritingController.createInteraction(sceneId, summary))
    }
    function deleteChapter(id) { return Utils.unwrap(WritingController.deleteChapter(id)) }
    function deleteScene(id) { return Utils.unwrap(WritingController.deleteScene(id)) }
    function deleteBeat(id) { return Utils.unwrap(WritingController.deleteBeat(id)) }
    function deleteInteraction(id) { return Utils.unwrap(WritingController.deleteInteraction(id)) }
    function chapterCast(id) { return Utils.unwrap(WritingController.chapterCast(id)) }
    function sceneCast(id) { return Utils.unwrap(WritingController.sceneCast(id)) }
    function interactionRelations(id) {
        return Utils.unwrap(WritingController.interactionRelations(id))
    }
    function projectLinks(projectId) {
        return Utils.unwrap(WritingController.projectLinks(projectId))
    }
    function setChapterCast(id, personaIds) {
        return Utils.unwrap(WritingController.setChapterCast(id, personaIds))
    }
    function setSceneCast(id, personaIds) {
        return Utils.unwrap(WritingController.setSceneCast(id, personaIds))
    }
    function setInteractionRelations(id, relationIds) {
        return Utils.unwrap(WritingController.setInteractionRelations(id, relationIds))
    }
    function moveChapter(id, volumeId, sortOrder) {
        return Utils.unwrap(WritingController.moveChapter(id, volumeId, sortOrder))
    }
    function reorderBeats(sceneId, beatIds) {
        return Utils.unwrap(WritingController.reorderBeats(sceneId, beatIds))
    }
    function applyChapterOrder(projectId, order) {
        return Utils.unwrap(WritingController.applyChapterOrder(projectId, order))
    }
}
