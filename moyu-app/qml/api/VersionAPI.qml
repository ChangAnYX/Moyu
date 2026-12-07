pragma Singleton

import QtQml
import MoyuApp
import "Utils.js" as Utils

QtObject {
    function createSnapshot(chapterId, label, kind) {
        return Utils.unwrap(VersionController.createSnapshot(chapterId, label, kind))
    }
    function renameVersion(id, label) {
        return Utils.unwrap(VersionController.renameVersion(id, label))
    }
    function compareVersions(leftId, rightId) {
        return Utils.unwrap(VersionController.compareVersions(leftId, rightId))
    }
    function restoreVersion(id) {
        return Utils.unwrap(VersionController.restoreVersion(id))
    }
}
