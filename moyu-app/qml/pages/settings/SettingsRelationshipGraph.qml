import QtQuick
import QtQuick.Layouts
import MoyuApp
import DesignKit as DK
Item {
    id: root
    enum EditorView { EditorCollapsed, EditorExpanded }
    objectName: "relationshipGraphPane"
    readonly property int revision: UiState.story.revision + UiState.timeline.revision
    Layout.fillWidth: true
    Layout.fillHeight: true
    property string focusKey: ""
    signal characterRequested(string id)
    signal loreRequested(string id)
    readonly property var nodes: revision >= 0 ? UiState.story.storyNodes().map(node => node.type === "character"
        ? Object.assign({}, node, { title: UiState.story.characterState(node.id, point).displayName || node.title })
        : node) : []
    readonly property var relations: revision >= 0 ? UiState.story.relationTypes() : []
    readonly property var events: revision >= 0 ? UiState.timeline.storyEvents("relation", "") : []
    property string selectedEventId: ""
    property string timelineAnchor: "latest"
    property string side: "after"
    property string selectedNodeKey: ""
    property string selectedRelationId: ""
    property int editorView: SettingsRelationshipGraph.EditorCollapsed
    readonly property var selectedEvent: events.find(event => event.id === selectedEventId) || null
    readonly property var point: selectedEvent
        ? { chapterId: selectedEvent.chapterId, sceneId: selectedEvent.sceneId || "",
            beatId: selectedEvent.beatId || "", order: selectedEvent.order, side: side }
        : { chapterId: timelineAnchor === "start" ? "__start__" : "__latest__" }
    readonly property var relationSnapshots: relations.map(relation => ({
        relation: relation, state: UiState.story.relationState(relation.id, point)
    }))
    readonly property var activeEdges: relationSnapshots.filter(entry => entry.state.active)
        .map(entry => entry.relation)
    readonly property var edgeSegments: graphCanvas.edgeSegments
    readonly property var selectedRelation: relations.find(relation => relation.id === selectedRelationId) || null
    readonly property var selectedNode: nodes.find(node => node.key === selectedNodeKey) || null
    readonly property var selectedState: relationSnapshots.find(entry => entry.relation.id === selectedRelationId)?.state || ({})
    readonly property var relationEvents: revision >= 0 && selectedRelation
        ? UiState.timeline.storyEvents("relation", selectedRelation.id) : []
    readonly property var catalogEntries: relationSnapshots.map(entry => {
        const state = entry.state
        return Object.assign({}, entry.relation, { status: state.active ? "生效" : state.lastNode ? "已结束" : "尚未建立" })
    })
    readonly property string selectedSourceLabel: selectedState.lastNode ? sourceLabel(selectedState.lastNode) : ""
    function selectRelation(id) { selectedRelationId = id; selectedNodeKey = "" }
    function selectNode(key) { selectedNodeKey = key; selectedRelationId = "" }
    function sourceLabel(source) {
        if (!source || !source.chapterId) return "故事起点"
        return "第 " + (UiState.writing.chapterById(source.chapterId).number || "?") + " 章 · " + source.title
    }
    onFocusKeyChanged: if (focusKey) selectNode(focusKey)

    DK.ScrollView {
        anchors.fill: parent
        clip: true
        contentWidth: availableWidth
        ColumnLayout {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            spacing: 12
            RowLayout {
                Layout.fillWidth: true
                Layout.topMargin: 3
                Layout.leftMargin: 2
                Layout.rightMargin: 2
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 3
                    Text { text: qsTr("RELATIONSHIP GRAPH"); color: AppTheme.blue; font.pixelSize: 10; font.bold: true; font.letterSpacing: 1 }
                    Text { text: qsTr("关系图"); color: AppTheme.text; font.pixelSize: 19; font.bold: true }
                    Text {
                        Layout.fillWidth: true
                        text: qsTr("人物与世界设定同为节点；连线只表示此位置已建立的并存关系。")
                        color: AppTheme.muted; font.pixelSize: 11; wrapMode: Text.Wrap
                    }
                }
                RowLayout {
                    spacing: 6
                    Row {
                        spacing: 3
                        DK.Icon { name: "circleFill"; color: AppTheme.muted; size: 8 }
                        Text { text: qsTr("人物"); color: AppTheme.muted; font.pixelSize: 10 }
                    }
                    Row {
                        spacing: 3
                        DK.Icon { name: "circleFill"; color: "#bc8b62"; size: 8 }
                        Text { text: qsTr("设定"); color: "#bc8b62"; font.pixelSize: 10 }
                    }
                    CompactButton {
                        iconName: "chevronRight"
                        iconOnRight: true
                        text: qsTr("建立关系类型")
                        onClicked: root.editorView = SettingsRelationshipGraph.EditorExpanded
                    }
                }
            }
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 39
                radius: 7
                color: "#26343a"
                border.color: "#40545a"
                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 12
                    anchors.rightMargin: 12
                    spacing: 10
                    Text { text: qsTr("当前查看位置"); color: "#a4bec1"; font.pixelSize: 10 }
                    Text {
                        Layout.fillWidth: true
                        text: root.selectedEvent
                              ? qsTr("第 %1 章 · %2 · %3").arg(root.selectedEvent.chapterNumber)
                                  .arg(root.selectedEvent.title).arg(root.side === "before" ? qsTr("事件前") : qsTr("事件后"))
                              : root.timelineAnchor === "start" ? qsTr("故事起点") : qsTr("最新位置")
                        color: AppTheme.text; font.pixelSize: 11; font.bold: true; elide: Text.ElideRight
                    }
                    DK.SegmentedControl {
                        visible: !!root.selectedEvent
                        tabHeight: 25
                        inset: 2
                        model: [qsTr("事件前"), qsTr("事件后")]
                        currentIndex: root.side === "before" ? 0 : 1
                        surfaceColor: AppTheme.panel
                        selectedColor: AppTheme.blueWash
                        selectedTextColor: AppTheme.blue
                        unselectedTextColor: AppTheme.muted
                        onActivated: index => root.side = index === 0 ? "before" : "after"
                    }
                    Text {
                        text: qsTr("%1 条生效关系 · %2 个节点").arg(root.activeEdges.length).arg(root.nodes.length)
                        color: AppTheme.muted; font.pixelSize: 10
                    }
                }
            }
            RelationGraphCanvas {
                id: graphCanvas
                nodes: root.nodes
                activeEdges: root.activeEdges
                selectedNodeKey: root.selectedNodeKey
                selectedRelationId: root.selectedRelationId
                onNodeSelected: key => root.selectNode(key)
                onRelationSelected: id => root.selectRelation(id)
            }
            RelationTimeline {
                events: root.events
                selectedEventId: root.selectedEventId
                timelineAnchor: root.timelineAnchor
                onPointSelected: id => {
                    if (id === "start" || id === "latest") {
                        root.selectedEventId = ""
                        root.timelineAnchor = id
                    } else {
                        root.selectedEventId = id
                        root.side = "after"
                    }
                }
            }
            RelationCatalog {
                relations: root.catalogEntries
                selectedRelationId: root.selectedRelationId
                onRelationSelected: id => root.selectRelation(id)
            }
            RowLayout {
                Layout.fillWidth: true
                Layout.bottomMargin: 24
                spacing: 12
                RelationSelectionDetails {
                    nodes: root.nodes
                    activeEdges: root.activeEdges
                    selectedNodeKey: root.selectedNodeKey
                    selectedNode: root.selectedNode
                    selectedRelation: root.selectedRelation
                    selectedState: root.selectedState
                    relationEvents: root.relationEvents
                    sourceLabel: root.selectedSourceLabel
                    onSourceRequested: (chapterId, eventId) => UiState.openEventSource(chapterId, eventId)
                    onEventSelected: id => { root.selectedEventId = id; root.side = "after" }
                    onNodeOpenRequested: (type, id) => {
                        if (type === "character") root.characterRequested(id)
                        else root.loreRequested(id)
                    }
                    onRelationFieldEdited: (relationId, field, value) => UiState.story.updateRelationField(relationId, field, value)
                }
                RelationTypeEditor {
                    id: typeEditor
                    nodes: root.nodes
                    viewIndex: root.editorView === SettingsRelationshipGraph.EditorExpanded
                               ? RelationTypeEditor.Expanded : RelationTypeEditor.Collapsed
                    onToggleRequested: root.editorView = root.editorView === SettingsRelationshipGraph.EditorCollapsed
                                       ? SettingsRelationshipGraph.EditorExpanded
                                       : SettingsRelationshipGraph.EditorCollapsed
                    onCreateRequested: draft => {
                        const id = UiState.story.createRelationType(draft)
                        if (id) {
                            root.selectRelation(id)
                            typeEditor.resetForm()
                            root.editorView = SettingsRelationshipGraph.EditorCollapsed
                        }
                    }
                }
            }
        }
    }
}
