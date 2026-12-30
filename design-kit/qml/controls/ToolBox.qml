pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls as QQC

Rectangle {
    id: root
    property string groupId: ""
    property string title: ""
    property var views: []
    property var groupActions: []
    property var groupHiddenActions: []
    property real headerHeight: 36
    property real viewHeaderHeight: 31
    signal viewCollapsed(string viewId, bool collapsed)
    signal viewResized(string viewId, real weight)
    signal viewHostReady(string viewId, Item host)
    signal actionTriggered(string kind, string itemId, string actionId)
    signal hiddenActionsChanged(string kind, string itemId, var actionIds)
    signal dragRequested(Item source, string kind, string itemId)
    color: Theme.neutralSurface
    implicitWidth: 280; implicitHeight: 420
    readonly property real totalWeight: views.reduce((sum, v) => sum + (v.collapsed ? 0 : Math.max(0.1, v.weight || 1)), 0)
    readonly property int expandedCount: views.filter(v => !v.collapsed).length
    readonly property real contentSpace: Math.max(expandedCount * 45, viewport.height - views.length * viewHeaderHeight)
    function insertionIndexAt(y: real): int {
        const position = y - viewport.y + viewport.contentY
        for (let i = 0; i < panes.count; i++) {
            const pane = panes.itemAt(i)
            if (pane && position < pane.y + pane.height / 2) return i
        }
        return panes.count
    }
    ToolHeader {
        width: parent.width; height: root.headerHeight
        title: root.title; itemId: root.groupId; itemKind: "group"
        collapsible: false; actions: root.groupActions
        hiddenActionIds: root.groupHiddenActions
        onActionTriggered: id => root.actionTriggered("group", root.groupId, id)
        onHiddenActionsChanged: ids => root.hiddenActionsChanged("group", root.groupId, ids)
        onDragRequested: (source, kind, id) => root.dragRequested(source, kind, id)
    }
    Flickable {
        id: viewport
        y: root.headerHeight; width: parent.width; height: Math.max(0, parent.height - y)
        contentWidth: width; contentHeight: column.height
        boundsBehavior: Flickable.StopAtBounds
        clip: true
        QQC.ScrollBar.vertical: ScrollBar {}
        Column {
            id: column
            width: viewport.width
            Repeater {
                id: panes
                model: root.views
                delegate: ToolViewPane {
                    id: pane
                    required property var modelData
                    required property int index
                    width: column.width
                    height: root.viewHeaderHeight + (collapsed ? 0 : root.contentSpace * Math.max(0.1, modelData.weight || 1) / Math.max(0.1, root.totalWeight))
                    viewId: modelData.id; title: modelData.title || modelData.id
                    collapsed: modelData.collapsed === true
                    draggable: modelData.movable !== false
                    actions: modelData.actions || []; hiddenActionIds: modelData.hiddenActions || []
                    headerHeight: root.viewHeaderHeight
                    onCollapsedRequested: value => root.viewCollapsed(viewId, value)
                    onHostReady: (id, host) => root.viewHostReady(id, host)
                    onActionTriggered: action => root.actionTriggered("view", viewId, action)
                    onHiddenActionsChanged: ids => root.hiddenActionsChanged("view", viewId, ids)
                    onDragRequested: (source, kind, id) => root.dragRequested(source, kind, id)
                    Rectangle {
                        anchors.bottom: parent.bottom
                        width: parent.width; height: 4; z: 3
                        visible: !pane.collapsed && pane.index < root.views.length - 1
                        color: resizeMouse.containsMouse || resizeMouse.pressed ? Theme.accentSurface : "transparent"
                        MouseArea {
                            id: resizeMouse
                            anchors.fill: parent; hoverEnabled: true
                            cursorShape: Qt.SplitVCursor
                            property real startY
                            property real startWeight
                            onPressed: mouse => { startY = mapToItem(root, mouse.x, mouse.y).y; startWeight = pane.modelData.weight || 1 }
                            onReleased: mouse => {
                                const delta = mapToItem(root, mouse.x, mouse.y).y - startY
                                root.viewResized(pane.viewId, Math.max(0.1, startWeight + delta / Math.max(45, root.contentSpace) * root.totalWeight * 2))
                            }
                        }
                    }
                }
            }
        }
        Text {
            anchors.centerIn: parent
            visible: root.views.length === 0
            text: qsTr("没有可见工具，可从工具清单重新打开")
            width: Math.max(0, parent.width - 32); wrapMode: Text.Wrap
            horizontalAlignment: Text.AlignHCenter
            color: Theme.neutralTextMuted; font.pixelSize: 12
        }
    }
}
