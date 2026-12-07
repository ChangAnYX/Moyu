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
    function deletePersona(id) { return write(StoryController.deletePersona(id), ["personas", "story_relations"]) }
    function deleteLoreEntry(id) { return write(StoryController.deleteLoreEntry(id), ["lore_entries", "story_relations"]) }
    function createRelation(fields) {
        return write(StoryController.createRelation(fields), ["story_relations"])
    }
    function updateRelation(record) {
        return write(StoryController.updateRelation(record), ["story_relations"])
    }
    function deleteRelation(id) { return write(StoryController.deleteRelation(id), ["story_relations"]) }
    function relationTargets(projectId, kind) {
        return Utils.unwrap(StoryController.relationTargets(projectId, kind))
    }
}
