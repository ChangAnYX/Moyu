import QtQuick
import "../../api/Utils.js" as ApiUtils
import "../../presentation/VersionProjection.js" as VersionProjection

QtObject {
    id: root
    required property var app

    readonly property string versionEntityKey: "chapter_versions"

    property var versionRows: []

    property string versionLoadError: ""

    property string versionSaveError: ""

    property bool importantVersionsOnly: false

    property string comparisonLeftId: ""

    property string comparisonRightId: ""

    property string comparisonMessage: ""

    property var comparisonResult: ({})

    readonly property int versionCount: versionRows.length

    readonly property int selectedVersionCount: versionRows.length

    property bool comparisonBusy: false

    readonly property bool comparisonReady: !!comparisonResult.left_id

    function versionError(error, fallback, notify) {
        console.warn("Version request failed:", error.code, error.message)
        const message = ApiUtils.userMessage(error, fallback, {
            400: qsTr("版本操作无效，请检查章节或版本"),
            404: qsTr("版本已不存在，请刷新后重试"),
            500: qsTr("版本数据暂时无法访问")
        })
        if (notify !== false) app.toastRequested(message)
        return message
    }

    function reloadVersions() {
        comparisonResult = ({})
        comparisonLeftId = ""
        comparisonRightId = ""
        comparisonMessage = ""
        if (!app.selectedChapterId) {
            versionRows = []
            versionLoadError = ""
            return true
        }
        try {
            versionRows = EntityAPI.listAll(versionEntityKey, {
                scope: { chapter_id: app.selectedChapterId },
                sort: [{ field: "created_at_ms", order: "desc" }]
            }).rows
            versionLoadError = ""
            versionSaveError = ""
            return true
        } catch (error) {
            versionRows = []
            versionLoadError = versionError(error, qsTr("加载版本失败"))
            return false
        }
    }

    function versions() {
        return VersionProjection.versions(versionRows)
    }

    function visibleVersions() {
        return versions().filter(row => !importantVersionsOnly || row.kind === "milestone")
    }

    function versionDiffRows() {
        return VersionProjection.diffRows(comparisonResult)
    }

    function versionAt(index) { return versionRows[index] || ({}) }

    function versionById(id) {
        const row = versionRows.find(item => item.id === id)
        return row ? Object.assign({}, row, { title: row.label || qsTr("未命名版本") }) : ({})
    }

    function versionIndexById(id) { return versionRows.findIndex(row => row.id === id) }

    function compareLatestVersions() {
        if (versionRows.length < 2) return false
        comparisonLeftId = versionRows[1].id
        comparisonRightId = versionRows[0].id
        return compareSelectedVersions()
    }

    function compareSelectedVersions() {
        if (!versionById(comparisonLeftId).id || !versionById(comparisonRightId).id) {
            comparisonResult = ({})
            comparisonMessage = qsTr("请选择两个版本")
            return false
        }
        comparisonBusy = true
        try {
            comparisonResult = VersionAPI.compareVersions(comparisonLeftId, comparisonRightId)
            comparisonMessage = comparisonResult.same ? qsTr("两个版本正文相同")
                : qsTr("字数变化：%1").arg(comparisonResult.word_count_delta)
            return true
        } catch (error) {
            comparisonResult = ({})
            comparisonMessage = versionError(error, qsTr("比较版本失败"))
            return false
        } finally { comparisonBusy = false }
    }

    function selectVersionForComparison(id, left) {
        if (!versionById(id).id) return false
        if (left) comparisonLeftId = id
        else comparisonRightId = id
        comparisonResult = ({})
        comparisonMessage = ""
        return true
    }

    function saveVersion(kind, values, id) {
        const label = (values.label || "").trim()
        if (!label) return { ok: false, message: qsTr("版本名称不能为空") }
        if (kind === "version" && !app.selectedChapterId)
            return { ok: false, message: qsTr("请先选择章节") }
        if (kind === "rename-version" && !versionById(id).id)
            return { ok: false, message: qsTr("版本不存在") }
        try {
            const row = kind === "version"
                ? VersionAPI.createSnapshot(app.selectedChapterId, label, "milestone")
                : VersionAPI.renameVersion(id, label)
            if (!row?.id) throw ApiUtils.apiError(500, "Invalid version response")
            if (!reloadVersions())
                return { ok: false, message: versionLoadError }
            versionSaveError = ""
            return { ok: true, id: row.id, message: "" }
        } catch (error) {
            versionSaveError = versionError(error, qsTr("保存版本失败"), false)
            return { ok: false, message: versionSaveError }
        }
    }

    function restoreVersion(id) {
        if (!versionById(id).id)
            return { ok: false, message: qsTr("版本不存在") }
        try {
            VersionAPI.restoreVersion(id)
            if (!app.writing.reloadWriting() || !reloadVersions())
                return { ok: false, message: versionLoadError || app.writing.writingLoadError }
            versionSaveError = ""
            return { ok: true, message: "" }
        } catch (error) {
            versionSaveError = versionError(error, qsTr("恢复版本失败"), false)
            return { ok: false, message: versionSaveError }
        }
    }
}
