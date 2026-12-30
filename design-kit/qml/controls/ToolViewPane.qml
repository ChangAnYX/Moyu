pragma ComponentBehavior: Bound
import QtQuick

Item {
    id: root
    property string viewId: ""
    property string title: ""
    property bool collapsed: false
    property bool draggable: true
    property var actions: []
    property var hiddenActionIds: []
    property real headerHeight: 31
    readonly property alias contentHost: body
    signal collapsedRequested(bool collapsed)
    signal actionTriggered(string actionId)
    signal hiddenActionsChanged(var actionIds)
    signal hostReady(string viewId, Item host)
    signal dragRequested(Item source, string kind, string itemId)
    clip: true
    function attachContent(): void { if (visible && !collapsed && viewId) hostReady(viewId, body) }
    onVisibleChanged: if (visible) Qt.callLater(attachContent)
    onCollapsedChanged: if (!collapsed) Qt.callLater(attachContent)
    Component.onCompleted: Qt.callLater(attachContent)
    ToolHeader {
        id: header
        width: parent.width; height: root.headerHeight
        title: root.title; itemId: root.viewId
        collapsed: root.collapsed; draggable: root.draggable
        actions: root.actions; hiddenActionIds: root.hiddenActionIds
        onToggleRequested: root.collapsedRequested(!root.collapsed)
        onActionTriggered: id => root.actionTriggered(id)
        onHiddenActionsChanged: ids => root.hiddenActionsChanged(ids)
        onDragRequested: (source, kind, id) => root.dragRequested(source, kind, id)
    }
    Rectangle { width: parent.width; height: 1; color: Theme.neutralBorder; opacity: 0.45 }
    Item {
        id: body
        y: root.headerHeight; width: parent.width
        height: Math.max(0, parent.height - y)
        visible: !root.collapsed
        clip: true
    }
}
