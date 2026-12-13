import QtQuick
import QtQuick.Layouts
import MoyuApp
import DesignKit as DK
Item {
    id: root
    required property var pageModel
    enum EditorView { EditorCollapsed, EditorExpanded }
    objectName: "relationshipGraphPane"
    Layout.fillWidth: true
    Layout.fillHeight: true
    property string focusKey: ""
    signal characterRequested(string id)
    signal loreRequested(string id)
    readonly property var nodes: root.pageModel.storyNodes().map(node => node.type === "character"
        ? Object.assign({}, node, { title: root.pageModel.characterState(node.id, point).displayName || node.title })
        : node)
    readonly property var relations: root.pageModel.relationTypes()
    readonly property var events: root.pageModel.storyEvents("relation", "")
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
        relation: relation, state: root.pageModel.relationState(relation.id, point)
    }))
    readonly property var activeEdges: relationSnapshots.filter(entry => entry.state.active)
        .map(entry => entry.relation)
    readonly property var edgeSegments: graphCanvas.edgeSegments
    readonly property var selectedRelation: relations.find(relation => relation.id === selectedRelationId) || null
    readonly property var selectedNode: nodes.find(node => node.key === selectedNodeKey) || null
    readonly property var selectedState: relationSnapshots.find(entry => entry.relation.id === selectedRelationId)?.state || ({})
    readonly property var relationEvents: selectedRelation
        ? root.pageModel.storyEvents("relation", selectedRelation.id) : []
    readonly property var catalogEntries: relationSnapshots.map(entry => {
        const state = entry.state
        return Object.assign({}, entry.relation, { status: state.active ? "生效" : state.lastNode ? "已结束" : "尚未建立" })
    })
    readonly property string selectedSourceLabel: selectedState.lastNode ? sourceLabel(selectedState.lastNode) : ""
    function selectRelation(id) { selectedRelationId = id; selectedNodeKey = "" }
    function selectNode(key) { selectedNodeKey = key; selectedRelationId = "" }
    function sourceLabel(source) {
        if (!source || !source.chapterId) return "故事起点"
        return "第 " + (root.pageModel.chapterById(source.chapterId).number || "?") + " 章 · " + source.title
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
            spacing: AppTheme.spacingMd
            RowLayout {
                Layout.fillWidth: true
                Layout.topMargin: 3
                Layout.leftMargin: 2
                Layout.rightMargin: 2
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 3
                    Text { text: qsTr("RELATIONSHIP GRAPH"); color: AppTheme.accent; font.pixelSize: AppTheme.fontSizeCaption; font.bold: true; font.letterSpacing: 1 }
                    Text { text: qsTr("关系图"); color: AppTheme.textPrimary; font.pixelSize: AppTheme.scaledFont(19); font.bold: true }
                    Text {
                        Layout.fillWidth: true
                        text: qsTr("人物与世界设定同为节点；连线只表示此位置已建立的并存关系。")
                        color: AppTheme.textSecondary; font.pixelSize: AppTheme.fontSizeBodySmall; wrapMode: Text.Wrap
                    }
                }
                RowLayout {
                    spacing: 6
                    Row {
                        spacing: 3
                        DK.Icon { name: "circleFill"; color: AppTheme.textSecondary; size: AppTheme.iconSizeXs }
                        Text { text: qsTr("人物"); color: AppTheme.textSecondary; font.pixelSize: AppTheme.fontSizeCaption }
                    }
                    Row {
                        spacing: 3
                        DK.Icon { name: "circleFill"; color: AppTheme.dataOrange; size: AppTheme.iconSizeXs }
                        Text { text: qsTr("设定"); color: AppTheme.dataOrange; font.pixelSize: AppTheme.fontSizeCaption }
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
                radius: AppTheme.panelRadius
                color: AppTheme.surfaceContainer
                border.color: AppTheme.outlineVariant
                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: AppTheme.spacingMd
                    anchors.rightMargin: AppTheme.spacingMd
                    spacing: 10
                    Text { text: qsTr("当前查看位置"); color: AppTheme.textSecondary; font.pixelSize: AppTheme.fontSizeCaption }
                    Text {
                        Layout.fillWidth: true
                        text: root.selectedEvent
                              ? qsTr("第 %1 章 · %2 · %3").arg(root.selectedEvent.chapterNumber)
                                  .arg(root.selectedEvent.title).arg(root.side === "before" ? qsTr("事件前") : qsTr("事件后"))
                              : root.timelineAnchor === "start" ? qsTr("故事起点") : qsTr("最新位置")
                        color: AppTheme.textPrimary; font.pixelSize: AppTheme.fontSizeBodySmall; font.bold: true; elide: Text.ElideRight
                    }
                    DK.SegmentedControl {
                        visible: !!root.selectedEvent
                        tabHeight: 25
                        inset: 2
                        model: [qsTr("事件前"), qsTr("事件后")]
                        currentIndex: root.side === "before" ? 0 : 1
                        backgroundColor: AppTheme.surfaceContainerLow
                        selectedBackgroundColor: AppTheme.accentContainer
                        selectedContentColor: AppTheme.accent
                        contentColor: AppTheme.textSecondary
                        onActivated: index => root.side = index === 0 ? "before" : "after"
                    }
                    Text {
                        text: qsTr("%1 条生效关系 · %2 个节点").arg(root.activeEdges.length).arg(root.nodes.length)
                        color: AppTheme.textSecondary; font.pixelSize: AppTheme.fontSizeCaption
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
                Layout.bottomMargin: AppTheme.spacingXl
                spacing: AppTheme.spacingMd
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
                    onRelationFieldEdited: (relationId, field, value) => root.pageModel.updateRelationField(relationId, field, value)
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
                        const id = root.pageModel.createRelationType(draft)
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
