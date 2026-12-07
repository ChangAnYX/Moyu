pragma Singleton

import QtQuick

QtObject {
    id: root

    property var state: null
    property string query: ""
    property var history: []
    property string lastModule: ""
    property bool restoring: false
    readonly property bool canGoBack: history.length > 0
    readonly property var results: {
        const commands = [
            { id: "nav.project", title: qsTr("项目"), detail: qsTr("打开项目总览") },
            { id: "nav.setting", title: qsTr("设定"), detail: qsTr("打开人物与世界设定") },
            { id: "nav.outline", title: qsTr("大纲"), detail: qsTr("打开全文、卷与章节大纲") },
            { id: "nav.chapter", title: qsTr("章节"), detail: qsTr("打开章节正文") },
            { id: "nav.review", title: qsTr("审阅"), detail: qsTr("打开版本与审阅") },
            { id: "nav.ideas", title: qsTr("灵感收件箱"), detail: qsTr("查看灵感") },
            { id: "action.newProject", title: qsTr("新建作品"), detail: qsTr("创建项目及首卷") },
            { id: "layout.sidebar", title: qsTr("侧边栏"), detail: qsTr("切换侧边栏显示") },
            { id: "layout.ai", title: qsTr("AI 协作台"), detail: qsTr("切换 AI 协作台显示") }
        ]
        const terms = query.trim().toLocaleLowerCase().split(/\s+/).filter(Boolean)
        return commands.filter(command =>
            ((state && state.currentProjectId) || command.id === "nav.ideas"
                || !command.id.startsWith("nav."))
            && terms.every(term => (command.title + " " + command.detail + " " + command.id)
                .toLocaleLowerCase().includes(term)))
    }

    function setQuery(value) { query = String(value || "") }

    function attach(stateObject) {
        state = stateObject
        resetNavigation()
    }

    function resetNavigation() {
        history = []
        lastModule = state ? state.module : ""
    }

    function recordNavigation(module) {
        if (!lastModule) {
            lastModule = module
            return
        }
        if (module === lastModule) return
        if (!restoring)
            history = history.concat([lastModule])
        lastModule = module
    }

    function goBack() {
        if (!state || !canGoBack) return false
        const previous = history[history.length - 1]
        history = history.slice(0, -1)
        restoring = true
        state.module = previous
        lastModule = previous
        restoring = false
        return true
    }

    function revertFailedNavigation(shownPage) {
        const modules = ["project", "setting", "outline", "chapter", "review", "ideas"]
        const previous = modules[shownPage]
        if (!state || !previous) return false
        if (history.length && history[history.length - 1] === previous)
            history = history.slice(0, -1)
        restoring = true
        state.module = previous
        lastModule = previous
        restoring = false
        return true
    }

    function executeCommand(id) {
        if (!state) return false
        if (id.startsWith("nav.")) {
            const module = id.slice(4)
            if (!state.currentProjectId || !["project", "setting", "outline",
                                               "chapter", "review", "ideas"].includes(module))
                return false
            state.module = module
            return true
        }
        switch (id) {
        case "layout.sidebar":
            state.railVisible = !state.railVisible
            return true
        case "layout.ai":
            state.aiVisible = !state.aiVisible
            return true
        default:
            return false
        }
    }
}
