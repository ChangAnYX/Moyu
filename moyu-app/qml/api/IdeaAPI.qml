pragma Singleton

import QtQml
import MoyuApp
import "Utils.js" as Utils

QtObject {
    function remove(id) {
        const result = Utils.unwrap(IdeaController.deleteIdea(id))
        DataChanges.changed("ideas", { project_id: UiState.currentProjectId })
        DataChanges.changed("idea_usages", { project_id: UiState.currentProjectId })
        return result
    }
}
