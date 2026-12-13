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
        anchors.margins: AppTheme.spacingMd
        spacing: AppTheme.spacingMd

        PageHeader {
            Layout.alignment: Qt.AlignTop
            eyebrow: "WORKFLOW / 01"
            Layout.fillWidth: true
            title: "项目"
            description: root.viewIndex === ProjectPage.Overview ? qsTr("作品信息与创作进展都在这里。")
                         : qsTr("%1 · 看板直接读取已有创作数据，无需另建情节线。").arg(root.projectTitle)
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
                height: AppTheme.dividerWidth
                z: -1
                color: AppTheme.outlineVariant
            }
        }

        RowLayout {
            visible: root.loadError !== ""
            Layout.fillWidth: true
            Text { Layout.fillWidth: true; text: root.loadError; color: AppTheme.errorColor; wrapMode: Text.Wrap }
            DK.Button { text: qsTr("重试"); onClicked: root.reload() }
        }

        RowLayout {
            visible: root.viewIndex === ProjectPage.Overview
            Layout.fillWidth: true
            spacing: AppTheme.spacingMd
            Panel {
                Layout.fillWidth: true
                Layout.preferredWidth: (root.width - 2 * AppTheme.spacingMd) * 0.64
                Layout.preferredHeight: 170
                gradient: Gradient {
                    GradientStop {
                        position: 0
                        color: AppTheme.accentContainer
                    }
                    GradientStop {
                        position: 1
                        color: AppTheme.surfaceContainerLow
                    }
                }
                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: AppTheme.spacingMd
                    spacing: AppTheme.spacingSm
                    RowLayout {
                        spacing: AppTheme.spacingSm
                        Text {
                            text: qsTr("CURRENT PROJECT")
                            color: AppTheme.accent
                            font.pixelSize: AppTheme.fontSizeCaption
                            font.bold: true
                            font.letterSpacing: AppTheme.labelLetterSpacing
                        }
                        Rectangle {
                            radius: Math.min(AppTheme.controlRadius, height / 2)
                            color: AppTheme.successContainer
                            Layout.preferredHeight: AppTheme.iconSizeMd
                            Layout.preferredWidth: statusText.implicitWidth + 18
                            Text {
                                id: statusText
                                anchors.centerIn: parent
                                text: qsTr("创作中")
                                color: AppTheme.success
                                font.pixelSize: AppTheme.fontSizeCaption
                            }
                        }
                    }
                    Text {
                        text: root.projectTitle
                        color: AppTheme.textPrimary
                        font.pixelSize: AppTheme.fontSizeTitle1
                        font.bold: true
                    }
                    Text {
                        text: root.projectSynopsis
                        color: AppTheme.textSecondary
                        font.pixelSize: AppTheme.fontSizeBody
                        wrapMode: Text.Wrap
                        Layout.fillWidth: true
                        maximumLineCount: 2
                        elide: Text.ElideRight
                    }
                    RowLayout {
                        spacing: AppTheme.spacingSm
                        Repeater {
                            model: [root.projectGenre, root.projectPov]
                            delegate: DK.Chip {
                                required property string modelData
                                horizontalPadding: AppTheme.spacingSm
                                text: modelData
                                backgroundColor: AppTheme.accentContainer
                                borderColor: AppTheme.accent
                                contentColor: AppTheme.textPrimary
                            }
                        }
                    }
                }
            }
            GridLayout {
                columns: 2
                columnSpacing: AppTheme.spacingMd
                rowSpacing: AppTheme.spacingMd
                Layout.preferredWidth: Math.min(300, Math.max(220,
                                          (root.width - 2 * AppTheme.spacingMd) * 0.32))
                Repeater {
                    model: [
                        {
                            label: qsTr("正文累计"),
                            value: root.totalWords.toLocaleString(),
                            unit: qsTr("字"),
                            iconName: "edit",
                            activeColor: AppTheme.accent
                        },
                        {
                            label: qsTr("章节大纲"),
                            value: root.chapterCount,
                            unit: qsTr("章"),
                            iconName: "document",
                            activeColor: AppTheme.success
                        },
                        {
                            label: qsTr("人物档案"),
                            value: root.characterCount,
                            unit: qsTr("人"),
                            iconName: "contact",
                            activeColor: AppTheme.secondaryAccent
                        },
                        {
                            label: qsTr("世界设定"),
                            value: root.loreCount,
                            unit: qsTr("条"),
                            iconName: "globe",
                            activeColor: AppTheme.warning
                        }
                    ]
                    delegate: Panel {
                        required property var modelData
                        Layout.fillWidth: true
                        Layout.minimumHeight: 80
                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: AppTheme.spacingMd
                            spacing: AppTheme.spacingNone
                            RowLayout {
                                Layout.fillWidth: true
                                Text {
                                    text: modelData.label
                                    color: AppTheme.textSecondary
                                    font.pixelSize: AppTheme.fontSizeCaption
                                    Layout.fillWidth: true
                                    wrapMode: Text.Wrap
                                }
                                DK.Icon {
                                    name: modelData.iconName
                                    color: AppTheme.textSecondary
                                    size: AppTheme.iconSizeSm
                                }
                            }
                            Item {
                                Layout.fillHeight: true
                            }
                            RowLayout {
                                Layout.fillWidth: true
                                Text {
                                    text: modelData.value
                                    color: AppTheme.textPrimary
                                    font.pixelSize: AppTheme.fontSizeTitle1
                                    Layout.fillWidth: true
                                    font.bold: true
                                }
                                Text {
                                    text: modelData.unit
                                    color: AppTheme.textTertiary
                                    font.pixelSize: AppTheme.fontSizeCaption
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
                    anchors.margins: AppTheme.spacingMd
                    spacing: AppTheme.spacingMd
                    RowLayout {
                        Layout.fillWidth: true
                        Text {
                            text: qsTr("作品基础信息")
                            color: AppTheme.textPrimary
                            font.pixelSize: AppTheme.fontSizeTitle3
                            font.bold: true
                        }
                        Item {
                            Layout.fillWidth: true
                        }
                        Text {
                            visible: root.projectSaveError !== ""
                            Layout.fillWidth: true
                            text: root.projectSaveError
                            color: AppTheme.errorColor
                            font.pixelSize: AppTheme.fontSizeBodySmall
                            wrapMode: Text.Wrap
                        }
                    }
                    GridLayout {
                        columns: 2
                        columnSpacing: AppTheme.spacingMd
                        rowSpacing: AppTheme.spacingMd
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
                color: AppTheme.textTertiary
                font.pixelSize: AppTheme.fontSizeBody
            }
        }
    }
}

