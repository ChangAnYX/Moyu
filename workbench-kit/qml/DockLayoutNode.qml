pragma ComponentBehavior: Bound
import QtQuick
import DesignKit as DK

Item {
    id: root
    required property var controller
    required property var node
    property string area: "left"
    property string hostId: "main"
    readonly property bool isSplit: node.type === "split"
    readonly property bool horizontal: node.orientation === "horizontal"
    readonly property real persistedRatio: { controller.stateRevision; return controller.ratio(node.id || "") }
    property real liveRatio: persistedRatio
    onPersistedRatioChanged: if (!resizeMouse.pressed) liveRatio = persistedRatio
    readonly property real extent: horizontal ? width : height
    readonly property real minimum: Math.min(110, Math.max(0, (extent - 5) / 2))
    readonly property real firstExtent: Math.max(0, Math.min(Math.max(0, extent - 5 - minimum), Math.max(minimum, (extent - 5) * liveRatio)))
    Loader {
        id: slotLoader
        anchors.fill: parent
        active: !root.isSplit && root.node.type === "slot"
        sourceComponent: Component {
            DockSlot { controller: root.controller; node: root.node; area: root.area; hostId: root.hostId }
        }
    }
    Item {
        id: first
        width: root.horizontal ? root.firstExtent : root.width
        height: root.horizontal ? root.height : root.firstExtent
        Loader {
            id: firstChild
            anchors.fill: parent
            function refresh(): void {
                if (!root.isSplit) { source = ""; return }
                setSource(Qt.resolvedUrl("DockLayoutNode.qml"), {controller: root.controller, node: root.node.children[0], area: root.area, hostId: root.hostId})
            }
            Component.onCompleted: refresh()
            Connections { target: root; function onNodeChanged(): void { firstChild.refresh() } }
        }
    }
    Rectangle {
        id: divider
        visible: root.isSplit
        x: root.horizontal ? root.firstExtent : 0
        y: root.horizontal ? 0 : root.firstExtent
        width: root.horizontal ? 5 : root.width
        height: root.horizontal ? root.height : 5
        color: resizeMouse.containsMouse || resizeMouse.pressed ? DK.Theme.accentSurface : DK.Theme.neutralBorder
        MouseArea {
            id: resizeMouse
            anchors.fill: parent; hoverEnabled: true
            cursorShape: root.horizontal ? Qt.SplitHCursor : Qt.SplitVCursor
            onPositionChanged: mouse => {
                if (!pressed) return
                const p = mapToItem(root, mouse.x, mouse.y)
                root.liveRatio = Math.max(0.08, Math.min(0.92, (root.horizontal ? p.x : p.y) / Math.max(1, root.extent - 5)))
            }
            onReleased: root.controller.setRatio(root.node.id, root.liveRatio)
        }
    }
    Item {
        x: root.horizontal ? root.firstExtent + 5 : 0
        y: root.horizontal ? 0 : root.firstExtent + 5
        width: root.horizontal ? Math.max(0, root.width - x) : root.width
        height: root.horizontal ? root.height : Math.max(0, root.height - y)
        Loader {
            id: secondChild
            anchors.fill: parent
            function refresh(): void {
                if (!root.isSplit) { source = ""; return }
                setSource(Qt.resolvedUrl("DockLayoutNode.qml"), {controller: root.controller, node: root.node.children[1], area: root.area, hostId: root.hostId})
            }
            Component.onCompleted: refresh()
            Connections { target: root; function onNodeChanged(): void { secondChild.refresh() } }
        }
    }
}
