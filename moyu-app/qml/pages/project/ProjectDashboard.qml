pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls as QQC
import QtQuick.Layouts
import MoyuApp
import DesignKit as DK
import "../../presentation/WorkspaceProjection.js" as Projection
import "../../api/Utils.js" as ApiUtils

DK.ScrollView {
    id: root
    objectName: "projectDashboard"
    signal personProgressionRequested(string id)
    clip: true
    contentWidth: availableWidth
    property var projectRow: ({})
    property var personaRows: []
    property var chapterRows: []
    property var eventRows: []
    property var relationRows: []
    property var chapterCastRows: []
    property var sceneRows: []
    property var volumeRows: []
    property string loadError: ""
    readonly property var board: Projection.dashboardData(
        personaRows, orderedChapters(), eventRows, relationRows,
        chapterCastRows, sceneRows, volumeRows)
    readonly property var chapters: board.chapters || []
    readonly property var people: board.people || []
    property string selectedPersonId: ""
    readonly property var selectedPerson: {
        for (const person of people) if (person.id === selectedPersonId) return person
        return people.length ? people[0] : null
    }
    readonly property var selectedEvents: {
        if (!selectedPerson) return []
        const result = []
        for (const chapter of chapters)
            for (const event of chapter.events || [])
                if ((event.subjectIds || []).indexOf(selectedPerson.id) >= 0) result.push(event)
        return result
    }
    readonly property var crossings: {
        const result = []
        for (const chapter of chapters) if (chapter.crossing) result.push(chapter)
        return result
    }
    readonly property var measures: [
        { label: "涉及人物", key: "changedIds", tone: "#315a70", text: qsTr("#c0eaff") },
        { label: "关系变化", key: "relations", tone: "#2d625b", text: qsTr("#c3f1df") },
        { label: "设定变化", key: "lore", tone: "#6b5538", text: qsTr("#ffe1aa") },
        { label: "复合事件", key: "compound", tone: "#70505e", text: qsTr("#ffd2e1") }
    ]

    function orderedChapters() {
        const ranks = new Map(volumeRows.map((row, index) => [row.id, index]))
        return chapterRows.slice().sort((a, b) =>
            (ranks.get(a.volume_id) ?? 999999) - (ranks.get(b.volume_id) ?? 999999)
            || a.sort_order - b.sort_order || a.id.localeCompare(b.id))
    }

    function reload() {
        if (!UiState.currentProjectId) return
        const scope = { project_id: UiState.currentProjectId }
        const active = [{ field: "is_archive", op: "eq", value: false }]
        try {
            const project = EntityAPI.get("projects", UiState.currentProjectId)
            const people = EntityAPI.listAll("personas", { scope: scope, filters: active,
                fields: ["id", "name", "role", "profile_kind", "color"] }).rows
            const volumes = EntityAPI.listAll("volumes", { scope: scope, filters: active,
                fields: ["id", "title", "sort_order"], sort: [{ field: "sort_order", order: "asc" }] }).rows
            const chapters = EntityAPI.listAll("chapters", { scope: scope, filters: active,
                fields: ["id", "title", "volume_id", "sort_order"] }).rows
            const scenes = EntityAPI.listAll("scenes", { scope: scope, filters: active,
                fields: ["id", "chapter_id"] }).rows
            const relations = EntityAPI.listAll("story_relations", { scope: scope, filters: active }).rows
            const events = TimelineAPI.eventsWithEffects(UiState.currentProjectId)
            const links = WritingAPI.projectLinks(UiState.currentProjectId)
            projectRow = project
            personaRows = people
            volumeRows = volumes
            chapterRows = chapters
            sceneRows = scenes
            relationRows = relations
            eventRows = events
            chapterCastRows = links.chapterCast || []
            loadError = ""
        } catch (error) {
            loadError = ApiUtils.userMessage(error, qsTr("加载看板失败"))
        }
    }

    Component.onCompleted: reload()
    Connections {
        target: DataChanges
        function onChanged(entityKey, scope) {
            if (["projects", "personas", "volumes", "chapters", "scenes",
                 "story_relations", "story_events"].includes(entityKey)
                    && (!scope?.project_id || scope.project_id === UiState.currentProjectId))
                root.reload()
        }
    }
    Connections {
        target: UiState
        function onCurrentProjectIdChanged() { root.reload() }
    }

    function chapterCountFor(fact, personId) {
        let count = 0
        for (const event of fact.events || [])
            if ((event.subjectIds || []).indexOf(personId) >= 0) ++count
        return count
    }
    function measureValue(fact, key) {
        return key === "changedIds" ? (fact.changedIds || []).length : Number(fact[key] || 0)
    }
    function openChapter(id) {
        UiState.selectedChapterId = id
        UiState.module = "outline"
    }
    function openPerson(id) {
        personProgressionRequested(id)
    }

    ColumnLayout {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        spacing: 14

        RowLayout {
            visible: root.loadError !== ""
            Layout.fillWidth: true
            Text { Layout.fillWidth: true; text: root.loadError; color: AppTheme.dangerText; wrapMode: Text.Wrap }
            DK.Button { text: qsTr("重试"); onClicked: root.reload() }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 9
            Repeater {
                model: [
                    { label: "人物", value: root.people.length, note: "含 " + root.board.npcCount + " 位临时角色" },
                    { label: "章节", value: root.chapters.length, note: "按大纲顺序" },
                    { label: "场景", value: root.board.sceneCount || 0, note: "已编排场景" },
                    { label: "确认事件", value: root.board.eventCount || 0, note: "只计已确认变化" },
                    { label: "交汇章节", value: root.board.crossingCount || 0, note: "根据已有事件计算" }
                ]
                delegate: MetricCard {
                    required property var modelData
                    Layout.fillWidth: true
                    Layout.preferredHeight: 80
                    label: modelData.label
                    value: String(modelData.value)
                    note: modelData.note
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: 265
            spacing: 14
            Panel {
                id: chapterDensityCard
                Layout.fillWidth: true
                Layout.preferredWidth: 650
                Layout.fillHeight: true
                ColumnLayout {
                    anchors.fill: parent
                    spacing: 0
                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.margins: 15
                        spacing: 3
                        Text { text: qsTr("章节密度"); color: AppTheme.text; font.pixelSize: AppTheme.scaledFont(14); font.bold: true }
                        Text { text: qsTr("蓝色为登场人数，橙色为确认事件；点击进入章节大纲"); color: AppTheme.dim; font.pixelSize: AppTheme.scaledFont(10); wrapMode: Text.Wrap }
                    }
                    DK.ScrollView {
                        scrollBarEdgeItem: chapterDensityCard
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        Layout.leftMargin: 15
                        Layout.rightMargin: 15
                        Layout.bottomMargin: 12
                        contentWidth: availableWidth
                        Column {
                            width: parent.width
                            spacing: 3
                            Repeater {
                                model: root.chapters
                                delegate: Rectangle {
                                    id: activityRow
                                    required property var modelData
                                    width: parent.width
                                    height: 30
                                    radius: 5
                                    color: activityHover.hovered ? AppTheme.panelHover : "transparent"
                                    RowLayout {
                                        anchors.fill: parent
                                        anchors.leftMargin: 5
                                        anchors.rightMargin: 5
                                        spacing: 8
                                        Text { Layout.preferredWidth: 65; text: qsTr("第 ") + activityRow.modelData.number + " 章"; color: AppTheme.text; font.pixelSize: 11 }
                                        Text { Layout.fillWidth: true; text: activityRow.modelData.title || "未命名"; color: AppTheme.text; font.pixelSize: 11; elide: Text.ElideRight }
                                        ColumnLayout {
                                            Layout.preferredWidth: 80
                                            spacing: 3
                                            Rectangle { Layout.preferredWidth: Math.min(80, Math.max(4, activityRow.modelData.castIds.length * 12)); Layout.preferredHeight: 4; radius: 2; color: AppTheme.blue }
                                            Rectangle { Layout.preferredWidth: Math.min(80, Math.max(4, activityRow.modelData.events.length * 12)); Layout.preferredHeight: 4; radius: 2; color: AppTheme.amber }
                                        }
                                        Text { Layout.preferredWidth: 85; text: activityRow.modelData.castIds.length + " 人 · " + activityRow.modelData.events.length + " 事件"; color: AppTheme.muted; font.pixelSize: 10; horizontalAlignment: Text.AlignRight }
                                    }
                                    HoverHandler { id: activityHover }
                                    TapHandler { onTapped: root.openChapter(activityRow.modelData.id) }
                                }
                            }
                        }
                    }
                    EmptyState { visible: root.chapters.length === 0; text: qsTr("尚无章节，请先在大纲创建。"); Layout.margins: 16 }
                }
            }
            Panel {
                id: storyLineCard
                Layout.fillWidth: true
                Layout.preferredWidth: 350
                Layout.fillHeight: true
                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 15
                    spacing: 10
                    ColumnLayout {
                        spacing: 3
                        Text { text: qsTr("故事主线"); color: AppTheme.text; font.pixelSize: 14; font.bold: true }
                        Text { text: qsTr("来自全文大纲；下方交汇由已确认事件计算"); color: AppTheme.dim; font.pixelSize: 10; wrapMode: Text.Wrap }
                    }
                    DK.ScrollView {
                        scrollBarEdgeItem: storyLineCard
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        contentWidth: availableWidth
                        Text {
                            width: parent.width
                            text: root.projectRow.master_outline || "尚未填写全文主线。"
                            color: AppTheme.muted; font.pixelSize: 12; lineHeight: 1.5; wrapMode: Text.Wrap
                        }
                    }
                    Rectangle { Layout.fillWidth: true; Layout.preferredHeight: 1; color: AppTheme.border }
                    Text { text: root.board.volumeCount + " 卷 · " + root.board.changedChapters + " 章有确认变化"; color: AppTheme.muted; font.pixelSize: 11 }
                }
            }
        }

        Panel {
            Layout.fillWidth: true
            Layout.preferredHeight: root.people.length && root.chapters.length ? Math.min(550, 215 + root.people.length * 43) : 145
            ColumnLayout {
                anchors.fill: parent
                spacing: 0
                ColumnLayout {
                    Layout.fillWidth: true; Layout.margins: 15; spacing: 3
                    Text { text: qsTr("人物时间线"); color: AppTheme.text; font.pixelSize: 14; font.bold: true }
                    Text { text: qsTr("实心数字 = 已确认变化次数；浅点 = 登场但无变化；空格 = 无记录"); color: AppTheme.dim; font.pixelSize: 10 }
                }
                Flickable {
                    visible: root.people.length > 0 && root.chapters.length > 0
                    Layout.fillWidth: true
                    Layout.preferredHeight: Math.min(310, 47 + root.people.length * 43)
                    Layout.leftMargin: 14; Layout.rightMargin: 14; Layout.bottomMargin: 12
                    clip: true
                    contentWidth: matrixColumn.width
                    contentHeight: matrixColumn.height
                    boundsBehavior: Flickable.StopAtBounds
                    QQC.ScrollBar.horizontal: QQC.ScrollBar { policy: QQC.ScrollBar.AsNeeded }
                    QQC.ScrollBar.vertical: QQC.ScrollBar { policy: QQC.ScrollBar.AsNeeded }
                    Column {
                        id: matrixColumn
                        width: Math.max(190 + root.chapters.length * 76, root.width - 45)
                        spacing: 0
                        Row {
                            height: 46
                            Rectangle {
                                width: 190; height: 46; color: "#29323c"; border.color: "#38434e"
                                Text { anchors.centerIn: parent; text: qsTr("人物 / 章节"); color: AppTheme.muted; font.pixelSize: 11 }
                            }
                            Repeater {
                                model: root.chapters
                                delegate: Rectangle {
                                    id: chapterHeading
                                    required property var modelData
                                    width: 76; height: 46; color: "#303a45"; border.color: "#38434e"
                                    Column {
                                        anchors.centerIn: parent; spacing: 2
                                        Text { anchors.horizontalCenter: parent.horizontalCenter; text: chapterHeading.modelData.number; color: AppTheme.text; font.pixelSize: 12; font.bold: true }
                                        Text { width: 68; text: chapterHeading.modelData.title; color: AppTheme.muted; font.pixelSize: 9; elide: Text.ElideRight; horizontalAlignment: Text.AlignHCenter }
                                    }
                                    TapHandler { onTapped: root.openChapter(chapterHeading.modelData.id) }
                                }
                            }
                        }
                        Repeater {
                            model: root.people
                            delegate: Row {
                                id: personRow
                                required property var modelData
                                readonly property var person: modelData
                                height: 43
                                Rectangle {
                                    width: 190; height: 43
                                    color: root.selectedPerson && root.selectedPerson.id === personRow.person.id ? "#3c5061" : "#29323c"
                                    border.color: "#38434e"
                                    Column {
                                        anchors.left: parent.left; anchors.leftMargin: 10; anchors.verticalCenter: parent.verticalCenter; spacing: 2
                                        Text { text: personRow.person.title || "未命名人物"; color: AppTheme.text; font.pixelSize: 11 }
                                        Text { text: personRow.person.role || "人物"; color: AppTheme.muted; font.pixelSize: 9 }
                                    }
                                    TapHandler { onTapped: root.selectedPersonId = personRow.person.id }
                                }
                                Repeater {
                                    model: root.chapters
                                    delegate: Rectangle {
                                        id: pointCell
                                        required property var modelData
                                        readonly property var fact: modelData
                                        readonly property int eventCount: root.chapterCountFor(fact, personRow.person.id)
                                        readonly property bool appears: fact.castIds.indexOf(personRow.person.id) >= 0
                                        width: 76; height: 43; color: "#232931"; border.color: "#38434e"
                                        Rectangle {
                                            anchors.centerIn: parent; width: 28; height: 28; radius: 14
                                            color: pointCell.eventCount ? "#3e7491" : pointCell.appears ? "#39424e" : "transparent"
                                            Text { anchors.centerIn: parent; text: pointCell.eventCount || (pointCell.appears ? "·" : ""); color: pointCell.eventCount ? "white" : "#9aabc0"; font.pixelSize: 13; font.bold: pointCell.eventCount > 0 }
                                        }
                                        TapHandler { onTapped: root.selectedPersonId = personRow.person.id }
                                    }
                                }
                            }
                        }
                    }
                }
                Text { visible: !root.people.length || !root.chapters.length; Layout.margins: 16; text: qsTr("先创建人物卡和章节，才能绘制人物时间线。"); color: AppTheme.muted; font.pixelSize: 12 }
                Rectangle {
                    visible: root.people.length > 0 && root.chapters.length > 0
                    Layout.fillWidth: true; Layout.fillHeight: true; Layout.leftMargin: 15; Layout.rightMargin: 15; Layout.bottomMargin: 14
                    radius: 7; color: "#222a32"; border.color: AppTheme.border
                    ColumnLayout {
                        anchors.fill: parent; anchors.margins: 12; spacing: 7
                        RowLayout {
                            Layout.fillWidth: true
                            ColumnLayout {
                                Layout.fillWidth: true; spacing: 2
                                Text { text: (root.selectedPerson ? root.selectedPerson.title : "") + " · 变化记录"; color: AppTheme.text; font.pixelSize: 12; font.bold: true }
                                Text { text: root.selectedEvents.length + " 件已确认事件 · 点击事件可跳到来源"; color: AppTheme.muted; font.pixelSize: 10 }
                            }
                            CompactButton { objectName: "dashboardOpenPerson"; iconName: "chevronRight"; iconOnRight: true; text: qsTr("打开人物进程"); enabled: root.selectedPerson !== null; onClicked: root.openPerson(root.selectedPerson.id) }
                        }
                        Flickable {
                            Layout.fillWidth: true; Layout.fillHeight: true; clip: true
                            contentWidth: eventRow.width; contentHeight: height
                            boundsBehavior: Flickable.StopAtBounds
                            Row {
                                id: eventRow
                                height: parent.height; spacing: 7
                                Repeater {
                                    model: root.selectedEvents
                                    delegate: Rectangle {
                                        id: eventCard
                                        required property var modelData
                                        width: 190; height: parent.height
                                        radius: 6; color: AppTheme.timelineEventSurface; border.color: AppTheme.timelineEventBorder
                                        ColumnLayout {
                                            anchors.fill: parent; anchors.margins: 9; spacing: 3
                                            Text { text: qsTr("第 ") + eventCard.modelData.chapterNumber + " 章"; color: AppTheme.timelineEventCaption; font.pixelSize: 10 }
                                            Text { Layout.fillWidth: true; text: eventCard.modelData.title || "已确认变化"; color: AppTheme.text; font.pixelSize: 11; font.bold: true; elide: Text.ElideRight }
                                            Text { Layout.fillWidth: true; text: eventCard.modelData.note || "已确认变化"; color: AppTheme.muted; font.pixelSize: 10; elide: Text.ElideRight }
                                        }
                                        TapHandler { onTapped: UiState.openEventSource(eventCard.modelData.chapterId, eventCard.modelData.id) }
                                    }
                                }
                            }
                            Text { visible: root.selectedEvents.length === 0; anchors.centerIn: parent; text: qsTr("没有已确认变化；登场安排仍显示在上方时间轴中。"); color: AppTheme.muted; font.pixelSize: 11 }
                        }
                    }
                }
            }
        }

        Panel {
            Layout.fillWidth: true
            Layout.preferredHeight: root.chapters.length ? 340 : 145
            ColumnLayout {
                anchors.fill: parent; spacing: 0
                ColumnLayout {
                    Layout.fillWidth: true; Layout.margins: 15; spacing: 3
                    Text { text: qsTr("剧情交汇热图"); color: AppTheme.text; font.pixelSize: 14; font.bold: true }
                    Text { text: qsTr("人物、关系、设定按章节汇总；多个人物被确认事件涉及，或单次事件有多项效果时标记交汇"); color: AppTheme.dim; font.pixelSize: 10; wrapMode: Text.Wrap }
                }
                HeatmapGrid {
                    visible: root.chapters.length > 0
                    Layout.fillWidth: true; Layout.preferredHeight: 221
                    Layout.leftMargin: 14; Layout.rightMargin: 14; Layout.bottomMargin: 10
                    cornerText: "变化类型 / 章节"
                    columns: root.chapters
                    rows: root.measures
                    columnTitle: chapter => String(chapter.number)
                    columnSubtitle: chapter => chapter.title
                    rowTitle: measure => measure.label
                    valueFor: (measure, chapter) => root.measureValue(chapter, measure.key)
                    toneFor: measure => measure.tone
                    textToneFor: measure => measure.text
                    markedFor: (measure, chapter) => chapter.crossing
                    onColumnActivated: chapter => root.openChapter(chapter.id)
                }
                Text { visible: !root.chapters.length; Layout.margins: 16; text: qsTr("先创建章节大纲，交汇热图会自动生成。"); color: AppTheme.muted; font.pixelSize: 12 }
                RowLayout {
                    visible: root.chapters.length > 0
                    Layout.fillWidth: true; Layout.leftMargin: 15; Layout.rightMargin: 15; Layout.bottomMargin: 14
                    spacing: 7
                    Text { text: qsTr("重点交汇"); color: AppTheme.text; font.pixelSize: 11; font.bold: true }
                    Text { visible: root.crossings.length === 0; text: qsTr("尚无确认事件构成的交汇。"); color: AppTheme.muted; font.pixelSize: 10 }
                    Repeater {
                        model: root.crossings.slice(0, 3)
                        delegate: Rectangle {
                            id: crossingCard
                            required property var modelData
                            Layout.fillWidth: true; Layout.preferredHeight: 40
                            radius: 5; color: "#3f382e"; border.color: "#785f42"
                            Column {
                                anchors.fill: parent; anchors.margins: 5
                                Text { text: qsTr("第 ") + crossingCard.modelData.number + " 章 · " + crossingCard.modelData.title; color: "#f4d3a0"; font.pixelSize: 10; elide: Text.ElideRight; width: parent.width }
                                Text { text: crossingCard.modelData.events.length + " 件确认事件 · " + crossingCard.modelData.compound + " 件复合事件"; color: "#d6b684"; font.pixelSize: 9 }
                            }
                            TapHandler { onTapped: root.openChapter(crossingCard.modelData.id) }
                        }
                    }
                }
            }
        }
    }
}
