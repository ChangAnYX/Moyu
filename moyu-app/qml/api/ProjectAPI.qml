pragma Singleton

import QtQml
import MoyuApp
import "Utils.js" as Utils

QtObject {
    function changed(keys, scope) {
        for (const key of keys) DataChanges.changed(key, scope || {})
    }
    function write(response, keys, scope) {
        const result = Utils.unwrap(response)
        changed(keys, scope)
        return result
    }
    function createWithFirstVolume(projectFields, volumeFields) {
        const result = Utils.unwrap(ProjectController.createProjectWithFirstVolume(projectFields, volumeFields))
        changed(["projects"], {})
        changed(["volumes"], { project_id: result.project.id })
        return result
    }
    function createVolume(projectId, title) {
        return write(ProjectController.createVolume(projectId, title), ["volumes"], { project_id: projectId })
    }
    function markOpened(id) { return write(ProjectController.markProjectOpened(id), ["projects"], {}) }
    function setArchived(id, archived) {
        return write(ProjectController.setProjectArchived(id, archived), ["projects"], {})
    }
    function remove(id) {
        const result = write(ProjectController.deleteProject(id), ["projects"], {})
        changed(["volumes", "chapters", "scenes", "scene_beats", "scene_interactions",
                 "personas", "lore_entries", "story_relations", "change_proposals",
                 "story_events", "chapter_versions", "ideas", "idea_usages"], { project_id: id })
        return result
    }
    function deleteVolume(id) {
        return write(ProjectController.deleteVolume(id), ["volumes"], { project_id: UiState.currentProjectId })
    }
    function reorderVolumes(projectId, volumeIds) {
        return write(ProjectController.reorderVolumes(projectId, volumeIds), ["volumes"], { project_id: projectId })
    }
    function moveChaptersAndDeleteVolume(id, replacementId) {
        return write(ProjectController.moveChaptersAndDeleteVolume(id, replacementId),
                     ["volumes", "chapters"], { project_id: UiState.currentProjectId })
    }
}
