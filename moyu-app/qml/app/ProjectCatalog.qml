import QtQml
import MoyuApp
import "../api/Utils.js" as ApiUtils

QtObject {
    id: root
    property var projectRows: []
    property string loadError: ""
    readonly property var currentProject: projectRows.find(row => row.id === UiState.currentProjectId) || ({})
    readonly property string projectTitle: currentProject.title || ""

    function projects() {
        return projectRows.map(row => ({ itemId: row.id, title: row.title,
                                        subtitle: row.genre || "" }))
    }

    function reload() {
        try {
            const page = EntityAPI.listAll("projects", {
                fields: ["id", "title", "genre", "last_opened_at_ms", "sort_order", "is_archive"],
                filters: [{ field: "is_archive", op: "eq", value: false }],
                sort: [{ field: "sort_order", order: "asc" }]
            })
            projectRows = page.rows
            loadError = ""
            if (!projectRows.some(row => row.id === UiState.currentProjectId))
                UiState.currentProjectId = projectRows[0]?.id || ""
            return true
        } catch (error) {
            loadError = ApiUtils.userMessage(error, qsTr("加载项目失败"))
            return false
        }
    }

    Component.onCompleted: reload()
    property Connections changes: Connections {
        target: DataChanges
        function onChanged(entityKey, scope) {
            if (entityKey === "projects") root.reload()
        }
    }
}
