pragma Singleton

import QtQml
import MoyuApp
import "Utils.js" as Utils

QtObject {
    function deletePersona(id) { return Utils.unwrap(StoryController.deletePersona(id)) }
    function deleteLoreEntry(id) { return Utils.unwrap(StoryController.deleteLoreEntry(id)) }
    function createRelation(fields) {
        return Utils.unwrap(StoryController.createRelation(fields))
    }
    function updateRelation(record) {
        return Utils.unwrap(StoryController.updateRelation(record))
    }
    function deleteRelation(id) { return Utils.unwrap(StoryController.deleteRelation(id)) }
    function relationTargets(projectId, kind) {
        return Utils.unwrap(StoryController.relationTargets(projectId, kind))
    }
}
