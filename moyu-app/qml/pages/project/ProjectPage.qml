import QtQuick
import QtQuick.Controls as QQC
import QtQuick.Layouts
import MoyuApp
import DesignKit as DK
import "../../api/Utils.js" as ApiUtils

Item {
    id: root
    objectName: "projectPage"
    enum View { Overview, Dashboard }
    signal personProgressionRequested(string id)
    clip: true
    property int viewIndex: ProjectPage.Overview
    property bool dashboardRequested: false
    readonly property bool dashboardLoading: dashboardLoader.status === Loader.Loading
    onViewIndexChanged: if (viewIndex === ProjectPage.Dashboard) dashboardRequested = true
    property var projectRow: ({})
    property var chapterRows: []
    property var personaRows: []
    property var loreRows: []
    property string loadError: ""
    property string projectSaveError: ""
    readonly property string projectTitle: projectRow.title || ""
    readonly property string projectGenre: projectRow.genre || ""
    readonly property string projectTheme: projectRow.theme || ""
    readonly property string projectPov: projectRow.pov || ""
    readonly property string projectStyle: projectRow.writing_style || ""
    readonly property string projectSynopsis: projectRow.synopsis || ""
    readonly property string projectRules: projectRow.ai_rules || ""
    readonly property int chapterCount: chapterRows.length
    readonly property int characterCount: personaRows.filter(row => row.profile_kind !== "npc").length
    readonly property int loreCount: loreRows.length
    readonly property int totalWords: chapterRows.reduce((sum, row) =>
        sum + String(row.body || "").replace(/\s/g, "").length, 0)

    function reload() {
        if (!UiState.currentProjectId) return
        const scope = { project_id: UiState.currentProjectId }
        const active = [{ field: "is_archive", op: "eq", value: false }]
        try {
            const project = EntityAPI.get("projects", UiState.currentProjectId)
            const chapters = EntityAPI.listAll("chapters", {
                scope: scope, fields: ["id", "body", "is_archive"], filters: active
            }).rows
            const people = EntityAPI.listAll("personas", {
                scope: scope, fields: ["id", "profile_kind", "is_archive"], filters: active
            }).rows
            const lore = EntityAPI.listAll("lore_entries", {
                scope: scope, fields: ["id", "is_archive"], filters: active
            }).rows
            projectRow = project
            chapterRows = chapters
            personaRows = people
            loreRows = lore
            loadError = ""
        } catch (error) {
            loadError = ApiUtils.userMessage(error, qsTr("加载项目概览失败"))
        }
    }

    function setProjectField(field, value) {
        const column = { title: "title", genre: "genre", theme: "theme", pov: "pov",
            style: "writing_style", synopsis: "synopsis", rules: "ai_rules" }[field]
        if (!column || !UiState.currentProjectId) return false
        if (column === "title" && !String(value).trim()) {
            projectSaveError = qsTr("书名不能为空")
            return false
        }
        try {
            EntityAPI.update("projects", UiState.currentProjectId, { [column]: value })
            projectSaveError = ""
            return true
        } catch (error) {
            projectSaveError = ApiUtils.userMessage(error, qsTr("保存项目资料失败"))
            return false
        }
    }

    function continueWriting() {
        if (!chapterRows.some(row => row.id === UiState.selectedChapterId))
            UiState.selectedChapterId = chapterRows[0]?.id || ""
        UiState.module = UiState.selectedChapterId ? "chapter" : "outline"
    }

    Component.onCompleted: reload()
    Connections {
        target: UiState
        function onCurrentProjectIdChanged() { root.reload() }
    }
    Connections {
        target: DataChanges
        function onChanged(entityKey, scope) {
            if (["projects", "chapters", "personas", "lore_entries"].includes(entityKey)
                    && (!scope?.project_id || scope.project_id === UiState.currentProjectId))
                root.reload()
        }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: AppTheme.pageMargin
        spacing: AppTheme.pageSpacing

        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: AppTheme.pageHeaderHeight
            PageHeader {
                Layout.fillHeight: true
                Layout.alignment: Qt.AlignTop
                eyebrow: "WORKFLOW / 01"
                title: "项目"
                description: root.viewIndex === ProjectPage.Overview ? qsTr("作品信息与创作进展都在这里。")
                             : qsTr("%1 · 看板直接读取已有创作数据，无需另建情节线。").arg(root.projectTitle)
            }
            Item {
                Layout.fillWidth: true
            }

            DK.Button {
                visible: root.viewIndex === ProjectPage.Overview
                Layout.alignment: Qt.AlignBottom
                iconName: "add"
                text: qsTr("新建项目")
                onClicked: UiState.requestForm("project", "")
            }
            DK.Button {
                visible: root.viewIndex === ProjectPage.Overview
                Layout.alignment: Qt.AlignBottom | Qt.AlignRight
                iconName: "chevronRight"
                iconOnRight: true
                text: qsTr("继续写作")
                primary: true
                onClicked: root.continueWriting()
            }
            DK.Button {
                visible: root.viewIndex === ProjectPage.Dashboard
                Layout.alignment: Qt.AlignBottom | Qt.AlignRight
                iconName: "chevronRight"
                iconOnRight: true
                text: qsTr("查看大纲")
                onClicked: UiState.module = "outline"
            }
        }
        DK.UnderlineTabBar {
            Layout.fillWidth: true
            Layout.preferredHeight: 38
            model: [qsTr("项目概览"), qsTr("数据看板")]
            currentIndex: root.viewIndex
            onActivated: index => root.viewIndex = index
            Rectangle {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                height: 1
                z: -1
                color: AppTheme.border
            }
        }

        RowLayout {
            visible: root.loadError !== ""
            Layout.fillWidth: true
            Text { Layout.fillWidth: true; text: root.loadError; color: AppTheme.dangerText; wrapMode: Text.Wrap }
            DK.Button { text: qsTr("重试"); onClicked: root.reload() }
        }

        RowLayout {
            visible: root.viewIndex === ProjectPage.Overview
            Layout.fillWidth: true
            Layout.preferredHeight: 170
            Layout.minimumHeight: 170
            spacing: AppTheme.sectionSpacing
            Panel {
                Layout.fillWidth: true
                Layout.minimumWidth: 260
                Layout.preferredWidth: (root.width - 2 * AppTheme.pageMargin) * 0.64
                Layout.preferredHeight: 170
                gradient: Gradient {
                    GradientStop {
                        position: 0
                        color: AppTheme.selection
                    }
                    GradientStop {
                        position: 1
                        color: AppTheme.panel
                    }
                }
                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: AppTheme.panelPadding
                    spacing: AppTheme.controlSpacing
                    RowLayout {
                        spacing: 8
                        Text {
                            text: qsTr("CURRENT PROJECT")
                            color: AppTheme.blue
                            font.pixelSize: 10
                            font.bold: true
                            font.letterSpacing: 1.2
                        }
                        Rectangle {
                            radius: Math.min(AppTheme.controlRadius, height / 2)
                            color: AppTheme.successSurface
                            Layout.preferredHeight: 23
                            Layout.preferredWidth: statusText.implicitWidth + 18
                            Text {
                                id: statusText
                                anchors.centerIn: parent
                                text: qsTr("创作中")
                                color: AppTheme.mint
                                font.pixelSize: 10
                            }
                        }
                    }
                    Text {
                        text: root.projectTitle
                        color: AppTheme.text
                        font.pixelSize: 26
                        font.bold: true
                    }
                    Text {
                        text: root.projectSynopsis
                        color: AppTheme.muted
                        font.pixelSize: 12
                        wrapMode: Text.Wrap
                        Layout.fillWidth: true
                        maximumLineCount: 2
                        elide: Text.ElideRight
                    }
                    RowLayout {
                        spacing: 8
                        Repeater {
                            model: [root.projectGenre, root.projectPov]
                            delegate: DK.Chip {
                                required property string modelData
                                height: 25
                                horizontalPadding: 8
                                text: modelData
                                surfaceColor: AppTheme.selection
                                outlineColor: AppTheme.selectionBorder
                                textColor: AppTheme.text
                            }
                        }
                    }
                }
            }
            GridLayout {
                columns: 2
                columnSpacing: AppTheme.controlSpacing
                rowSpacing: AppTheme.controlSpacing
                Layout.preferredWidth: Math.min(300, Math.max(220,
                                          (root.width - 2 * AppTheme.pageMargin) * 0.32))
                Layout.minimumWidth: 220
                Layout.maximumWidth: 310
                Repeater {
                    model: [
                        {
                            label: qsTr("正文累计"),
                            value: root.totalWords.toLocaleString(),
                            unit: qsTr("字"),
                            iconName: "edit",
                            tone: AppTheme.blue
                        },
                        {
                            label: qsTr("章节大纲"),
                            value: root.chapterCount,
                            unit: qsTr("章"),
                            iconName: "document",
                            tone: AppTheme.mint
                        },
                        {
                            label: qsTr("人物档案"),
                            value: root.characterCount,
                            unit: qsTr("人"),
                            iconName: "contact",
                            tone: AppTheme.violet
                        },
                        {
                            label: qsTr("世界设定"),
                            value: root.loreCount,
                            unit: qsTr("条"),
                            iconName: "globe",
                            tone: AppTheme.amber
                        }
                    ]
                    delegate: Panel {
                        required property var modelData
                        Layout.fillWidth: true
                        Layout.minimumHeight: 80
                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: AppTheme.panelPadding
                            spacing: 0
                            RowLayout {
                                Layout.fillWidth: true
                                Text {
                                    text: modelData.label
                                    color: AppTheme.muted
                                    font.pixelSize: 10
                                    Layout.fillWidth: true
                                    wrapMode: Text.Wrap
                                }
                                DK.Icon {
                                    name: modelData.iconName
                                    color: modelData.tone
                                    size: 14
                                }
                            }
                            Item {
                                Layout.fillHeight: true
                            }
                            RowLayout {
                                Layout.fillWidth: true
                                Text {
                                    text: modelData.value
                                    color: AppTheme.text
                                    font.pixelSize: 23
                                    Layout.fillWidth: true
                                    font.bold: true
                                }
                                Text {
                                    text: modelData.unit
                                    color: AppTheme.dim
                                    font.pixelSize: 10
                                }
                            }
                        }
                    }
                }
            }
        }
        Panel {
            visible: root.viewIndex === ProjectPage.Overview
            Layout.fillWidth: true
            Layout.fillHeight: true
            DK.ScrollView {
                anchors.fill: parent
                contentWidth: availableWidth
                ColumnLayout {
                    id: projectForm
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.margins: AppTheme.panelPadding
                    spacing: AppTheme.sectionSpacing
                    RowLayout {
                        Layout.fillWidth: true
                        ColumnLayout {
                            spacing: 3
                            Text {
                                text: qsTr("作品基础信息")
                                color: AppTheme.text
                                font.pixelSize: 14
                                font.bold: true
                            }
                            Text {
                                text: qsTr("字段修改后会立即保存。")
                                color: AppTheme.dim
                                font.pixelSize: 10
                            }
                        }
                        Item {
                            Layout.fillWidth: true
                        }
                        Text {
                            text: qsTr("自动保存")
                            color: AppTheme.mint
                            font.pixelSize: 10
                        }
                    }
                    Text {
                        visible: root.projectSaveError !== ""
                        Layout.fillWidth: true
                        text: root.projectSaveError
                        color: AppTheme.dangerText
                        font.pixelSize: 11
                        wrapMode: Text.Wrap
                    }
                    GridLayout {
                        columns: 2
                        columnSpacing: AppTheme.sectionSpacing
                        rowSpacing: AppTheme.sectionSpacing
                        Layout.fillWidth: true
                        FieldSingleLine {
                            Layout.fillWidth: true
                            label: "书名"
                            value: root.projectTitle
                            placeholder: "例如：星海遗孤"
                            onEdited: text => root.setProjectField("title", text)
                        }
                        FieldSingleLine {
                            Layout.fillWidth: true
                            label: "类型"
                            value: root.projectGenre
                            placeholder: "例如：科幻悬疑"
                            onEdited: text => root.setProjectField("genre", text)
                        }
                        FieldSingleLine {
                            Layout.fillWidth: true
                            label: "题材 / 核心议题"
                            value: root.projectTheme
                            placeholder: "故事想讨论什么？"
                            onEdited: text => root.setProjectField("theme", text)
                        }
                        FieldSingleLine {
                            Layout.fillWidth: true
                            label: "叙事视角"
                            value: root.projectPov
                            placeholder: "人称、视角与信息边界"
                            onEdited: text => root.setProjectField("pov", text)
                        }
                        FieldMultiLine {
                            Layout.fillWidth: true
                            label: "默认文风"
                            value: root.projectStyle
                            placeholder: "节奏、句式、意象与表达习惯"
                            fieldHeight: 72
                            onEdited: text => root.setProjectField("style", text)
                        }
                        FieldMultiLine {
                            Layout.fillWidth: true
                            label: "作品简介"
                            value: root.projectSynopsis
                            placeholder: "一句话梗概或完整简介"
                            fieldHeight: 72
                            onEdited: text => root.setProjectField("synopsis", text)
                        }
                        FieldMultiLine {
                            Layout.columnSpan: 2
                            Layout.fillWidth: true
                            label: "AI 创作规则"
                            value: root.projectRules
                            placeholder: "AI 仅提供候选；重要设定不得擅自改写"
                            fieldHeight: 72
                            onEdited: text => root.setProjectField("rules", text)
                        }
                    }
                }
            }
        }
        Loader {
            id: dashboardLoader
            objectName: "projectDashboardLoader"
            visible: root.viewIndex === ProjectPage.Dashboard && status === Loader.Ready
            Layout.fillWidth: true
            Layout.fillHeight: true
            asynchronous: true
            active: root.dashboardRequested
            sourceComponent: Component {
                ProjectDashboard {
                    onPersonProgressionRequested: id => root.personProgressionRequested(id)
                }
            }
        }
        Item {
            visible: root.viewIndex === ProjectPage.Dashboard
                     && dashboardLoader.status !== Loader.Ready
            Layout.fillWidth: true
            Layout.fillHeight: true
            Text {
                anchors.centerIn: parent
                text: qsTr("正在打开数据看板…")
                color: AppTheme.dim
                font.pixelSize: 12
            }
        }
    }
}

