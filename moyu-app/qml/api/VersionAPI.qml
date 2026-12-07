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
    function createSnapshot(chapterId, label, kind) {
        return write(VersionController.createSnapshot(chapterId, label, kind), ["chapter_versions"])
    }
    function renameVersion(id, label) {
        return write(VersionController.renameVersion(id, label), ["chapter_versions"])
    }
    function compareVersions(leftId, rightId) {
        return Utils.unwrap(VersionController.compareVersions(leftId, rightId))
    }
    function restoreVersion(id) {
        return write(VersionController.restoreVersion(id), ["chapter_versions", "chapters"])
    }
}
