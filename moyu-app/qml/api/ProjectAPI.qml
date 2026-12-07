pragma Singleton

import QtQml
import MoyuApp
import "Utils.js" as Utils

QtObject {
    function createWithFirstVolume(projectFields, volumeFields) {
        return Utils.unwrap(ProjectController.createProjectWithFirstVolume(projectFields, volumeFields))
    }
    function createVolume(projectId, title) {
        return Utils.unwrap(ProjectController.createVolume(projectId, title))
    }
    function markOpened(id) { return Utils.unwrap(ProjectController.markProjectOpened(id)) }
    function setArchived(id, archived) {
        return Utils.unwrap(ProjectController.setProjectArchived(id, archived))
    }
    function remove(id) { return Utils.unwrap(ProjectController.deleteProject(id)) }
    function deleteVolume(id) { return Utils.unwrap(ProjectController.deleteVolume(id)) }
    function reorderVolumes(projectId, volumeIds) {
        return Utils.unwrap(ProjectController.reorderVolumes(projectId, volumeIds))
    }
    function moveChaptersAndDeleteVolume(id, replacementId) {
        return Utils.unwrap(ProjectController.moveChaptersAndDeleteVolume(id, replacementId))
    }
}
