import QtQuick
import "../api/Utils.js" as ApiUtils

QtObject {
    id: root
    required property var app

    readonly property string projectEntityKey: "projects"

    property var projectRows: []

    property string projectsLoadError: ""

    property string projectSaveError: ""

    readonly property var currentProjectRecord: projectById(app.currentProjectId)

    readonly property string projectTitle: currentProjectRecord.title || ""

    readonly property string projectGenre: currentProjectRecord.genre || ""

    readonly property string projectTheme: currentProjectRecord.theme || ""

    readonly property string projectPov: currentProjectRecord.pov || ""

    readonly property string projectStyle: currentProjectRecord.writing_style || ""

    readonly property string projectSynopsis: currentProjectRecord.synopsis || ""

    readonly property string projectRules: currentProjectRecord.ai_rules || ""

    readonly property string masterOutline: currentProjectRecord.master_outline || ""

    function projectById(id) {
        for (const row of projectRows)
            if (row.id === id) return row
        return ({})
    }

    function projectError(error, fallback, messages, notify) {
        console.warn("Project request failed:", error.code, error.message)
        const message = ApiUtils.userMessage(error, fallback, messages || {
            400: qsTr("项目数据无效，请检查后重试"),
            404: qsTr("项目不存在，请刷新列表"),
            500: qsTr("项目数据暂时无法访问")
        })
        if (notify !== false) app.toastRequested(message)
        return message
    }

    function reloadProjects(preferredId) {
        try {
            const page = EntityAPI.listAll(projectEntityKey, {
                filters: [{ field: "is_archive", op: "eq", value: false }],
                sort: [{ field: "sort_order", order: "asc" }]
            })
            projectRows = page.rows
            projectsLoadError = ""
            projectSaveError = ""
            const preferred = preferredId || app.currentProjectId
            if (projectRows.some(row => row.id === preferred))
                app.currentProjectId = preferred
            else
                app.currentProjectId = projectRows.length ? projectRows[0].id : ""
            return true
        } catch (error) {
            projectsLoadError = projectError(error, qsTr("加载项目失败"))
            return false
        }
    }

    function projects() {
        return projectRows.map(row => ({
            itemId: row.id, title: row.title, subtitle: row.genre || ""
        }))
    }

    function selectProject(id) {
        try {
            const opened = ProjectAPI.markOpened(id)
            if (!opened || opened.id !== id)
                throw ApiUtils.apiError(500, "Invalid project response")
            projectRows = projectRows.map(row => row.id === id ? opened : row)
            app.currentProjectId = id
            projectSaveError = ""
            return true
        } catch (error) {
            projectError(error, qsTr("无法打开项目"))
            return false
        }
    }

    function setProjectField(field, value) {
        if (!app.currentProjectId) return false
        const columns = {
            title: "title", genre: "genre", theme: "theme", pov: "pov",
            style: "writing_style", synopsis: "synopsis", rules: "ai_rules",
            master_outline: "master_outline"
        }
        const column = columns[field]
        if (!column) return false
        if (column === "title" && !value.trim()) {
            projectSaveError = qsTr("书名不能为空")
            return false
        }
        try {
            const updated = EntityAPI.update(projectEntityKey, app.currentProjectId,
                                             { [column]: value })
            if (!updated || updated.id !== app.currentProjectId)
                throw ApiUtils.apiError(500, "Invalid project update response")
            projectRows = projectRows.map(row => row.id === updated.id ? updated : row)
            projectSaveError = ""
            app.projectContextChanged()
            return true
        } catch (error) {
            projectSaveError = projectError(error, qsTr("保存项目资料失败"), null, false)
            return false
        }
    }

    function createWithFirstVolume(values) {
        const title = (values.title || "").trim()
        const firstVolume = (values.volume_title || "").trim()
        if (!title) return { ok: false, message: qsTr("书名不能为空") }
        if (!firstVolume) return { ok: false, message: qsTr("首卷名称不能为空") }
        try {
            const created = ProjectAPI.createWithFirstVolume(
                { title: title, genre: (values.genre || "").trim() },
                { title: firstVolume })
            if (!created?.project?.id)
                throw ApiUtils.apiError(500, "Invalid project creation response")
            projectRows = projectRows.concat([created.project])
            projectSaveError = ""
            app.currentProjectId = created.project.id
            return { ok: true, id: created.project.id, message: "" }
        } catch (error) {
            projectSaveError = projectError(error, qsTr("新建项目失败"), null, false)
            return { ok: false, message: projectSaveError }
        }
    }

    function changeAvailability(id, archive) {
        if (!projectRows.some(row => row.id === id))
            return { ok: false, message: qsTr("项目已不存在，请刷新列表") }
        try {
            if (archive) ProjectAPI.setArchived(id, true)
            else ProjectAPI.remove(id)
            projectRows = projectRows.filter(row => row.id !== id)
            projectSaveError = ""
            if (app.currentProjectId === id)
                app.currentProjectId = projectRows[0]?.id || ""
            app.projectContextChanged()
            return { ok: true, message: "" }
        } catch (error) {
            projectSaveError = projectError(error, qsTr("项目操作失败"), {
                400: qsTr("至少需要保留一个未归档项目"),
                404: qsTr("项目已不存在，请刷新列表"),
                500: qsTr("项目操作失败，请稍后重试")
            }, false)
            return { ok: false, message: projectSaveError }
        }
    }
}
