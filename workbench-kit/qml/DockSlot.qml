pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls as QQC
import DesignKit as DK

Item {
    id: root
    required property var controller
    required property var node
    property string area: "left"
    property string hostId: "main"
    property string forcedGroup: ""
    readonly property string slotId: node.id || ""
    readonly property var groups: { controller.layout; controller.stateRevision; return controller.slotGroups(slotId) }
    readonly property string groupId: { controller.layout; controller.stateRevision; return forcedGroup || controller.activeGroup(slotId) }
    readonly property var groupInfo: { controller.layout; return controller.group(groupId) }
    readonly property bool labels: { controller.stateRevision; return controller.metric("iconLabels", false) }
    property var localHidden: ({})
    function management(kind: string, id: string): var {
        const isGroup = kind === "group"
        const def = isGroup ? {} : controller.tool(id)
        const canSplit = isGroup ? groups.length > 1 : controller.visibleViews(groupId).length > 1
        return [
            {id: "@float", text: qsTr("浮动窗口"), glyph: "↗", enabled: def.floatable !== false, alwaysVisible: false},
            {id: "@maximize", text: qsTr("最大化 / 还原"), glyph: "□", visible: isGroup, alwaysVisible: false},
            {id: "@hide", text: qsTr("隐藏"), glyph: "×", enabled: def.closable !== false, alwaysVisible: false},
            {id: "@left", text: qsTr("移动到左侧"), overflowOnly: true},
            {id: "@right", text: qsTr("移动到右侧"), overflowOnly: true},
            {id: "@bottom", text: qsTr("移动到下方"), overflowOnly: true},
            {id: "@split-right", text: qsTr("拆分到右侧"), overflowOnly: true, enabled: canSplit},
            {id: "@split-bottom", text: qsTr("拆分到下方"), overflowOnly: true, enabled: canSplit},
            {id: "@dock", text: qsTr("停靠回主窗口"), overflowOnly: true, visible: isGroup && hostId !== "main"},
            {id: "@rename", text: qsTr("重命名工具组"), overflowOnly: true, visible: isGroup}
        ].filter(a => a.visible !== false)
    }
    function dispatch(kind: string, id: string, action: string): void {
        if (action === "@hide") { if (kind === "group") controller.hideGroup(id); else controller.hideTool(id) }
        else if (action === "@float") controller.floatItem(kind, id)
        else if (action === "@maximize") controller.toggleMaximized(groupId)
        else if (action === "@dock") controller.dockGroup(id)
        else if (action === "@left" || action === "@right" || action === "@bottom") controller.moveToArea(kind, id, action.slice(1))
        else if (action === "@split-right" || action === "@split-bottom") controller.split(kind, id, slotId, action.slice(7))
        else if (action === "@rename") { renameInput.text = groupInfo.title || ""; renameDialog.open() }
        else controller.triggerAction(id, action)
    }
    function beginDrag(source, kind, id): void { Qt.callLater(() => controller.startDrag(source, kind, id)) }
    DK.ToolGroupNavigation {
        id: navigation
        anchors.left: parent.left; anchors.top: parent.top; anchors.bottom: parent.bottom
        width: visible ? implicitWidth : 0
        visible: root.area === "left" && !root.forcedGroup
        model: root.groups; currentId: root.groupId; showLabels: root.labels
        onActivated: id => root.controller.activateGroup(root.slotId, id)
        onDragRequested: (source, kind, id) => root.beginDrag(source, kind, id)
    }
    Item {
        id: selector
        x: navigation.width; width: Math.max(0, parent.width - x)
        height: visible ? 36 : 0
        visible: root.area !== "left" && !root.forcedGroup
        DK.ComboBox {
            anchors.fill: parent; anchors.margins: 3
            visible: root.area === "right"
            model: root.groups
            textRole: "title"
            currentIndex: root.groups.findIndex(g => g.id === root.groupId)
            onActivated: index => { if (root.groups[index]) root.controller.activateGroup(root.slotId, root.groups[index].id) }
        }
        Flickable {
            anchors.fill: parent; anchors.leftMargin: 12
            visible: root.area !== "right"
            contentWidth: tabs.implicitWidth; clip: true
            boundsBehavior: Flickable.StopAtBounds
            DK.UnderlineTabBar {
                id: tabs
                height: parent.height
                model: root.groups.map(g => g.title)
                currentIndex: root.groups.findIndex(g => g.id === root.groupId)
                tabHeight: 35
                onActivated: index => { if (root.groups[index]) root.controller.activateGroup(root.slotId, root.groups[index].id) }
            }
        }
    }
    DK.ToolBox {
        id: toolbox
        objectName: "toolbox-" + root.groupId
        x: navigation.width; y: selector.height
        width: Math.max(0, parent.width - x); height: Math.max(0, parent.height - y)
        groupId: root.groupId; title: root.groupInfo.title || qsTr("工具")
        groupActions: root.management("group", root.groupId)
        groupHiddenActions: root.localHidden["group:" + root.groupId] || []
        views: {
            root.controller.layout; root.controller.stateRevision
            return root.controller.visibleViews(root.groupId).map(id => {
                const def = root.controller.tool(id)
                return {id: id, title: def.title, collapsed: root.controller.isCollapsed(id),
                    weight: root.controller.viewWeight(id), movable: def.movable,
                    actions: (def.actions || []).concat(root.management("view", id)),
                    hiddenActions: root.localHidden["view:" + id] || []}
            })
        }
        onViewCollapsed: (id, collapsed) => root.controller.setCollapsed(id, collapsed)
        onViewResized: (id, weight) => root.controller.setViewWeight(id, weight)
        onViewHostReady: (id, host) => root.controller.attachView(id, host)
        onActionTriggered: (kind, id, action) => root.dispatch(kind, id, action)
        onHiddenActionsChanged: (kind, id, values) => { let map = Object.assign({}, root.localHidden); map[kind + ":" + id] = values; root.localHidden = map }
        onDragRequested: (source, kind, id) => root.beginDrag(source, kind, id)
    }
    Rectangle { anchors.left: parent.left; width: 1; height: parent.height; color: DK.Theme.neutralBorder; opacity: 0.6 }
    DockDropOverlay {
        anchors.fill: parent
        controller: root.controller; slotId: root.slotId
        indexAt: y => toolbox.insertionIndexAt(y - toolbox.y)
    }
    QQC.Dialog {
        id: renameDialog
        parent: QQC.Overlay.overlay
        anchors.centerIn: parent
        title: qsTr("重命名工具组")
        modal: true
        standardButtons: QQC.Dialog.Ok | QQC.Dialog.Cancel
        onAccepted: root.controller.renameGroup(root.groupId, renameInput.text)
        QQC.TextField { id: renameInput; width: 240; selectByMouse: true }
    }
}
