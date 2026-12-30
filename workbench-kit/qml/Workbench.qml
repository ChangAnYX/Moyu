pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls as QQC
import QtQml.Models
import DesignKit as DK

Item {
    id: root
    required property var controller
    default property alias centralContent: center.data
    property bool showLayoutToolbar: true
    readonly property string maximizedGroup: { controller.stateRevision; return controller.maximized("main") }
    readonly property real desiredLeft: { controller.stateRevision; return controller.metric("leftWidth", 280) }
    readonly property real desiredRight: { controller.stateRevision; return controller.metric("rightWidth", 270) }
    readonly property real desiredBottom: { controller.stateRevision; return controller.metric("bottomHeight", 220) }
    readonly property bool showLeft: { controller.stateRevision; return controller.metric("leftVisible", true) }
    readonly property bool showRight: { controller.stateRevision; return controller.metric("rightVisible", true) }
    readonly property bool showBottom: { controller.stateRevision; return controller.metric("bottomVisible", true) }
    readonly property string bottomSpan: { controller.stateRevision; return controller.metric("bottomSpan", "centerRight") }
    readonly property real leftSize: showLeft ? Math.min(desiredLeft, Math.max(80, width * 0.31)) : 0
    readonly property real rightSize: showRight ? Math.min(desiredRight, Math.max(80, width * 0.31)) : 0
    readonly property real bottomSize: showBottom ? Math.min(desiredBottom, Math.max(90, workspace.height * 0.6)) : 0
    readonly property bool coverLeft: bottomSpan === "full" || bottomSpan === "leftCenter"
    readonly property bool coverRight: bottomSpan === "full" || bottomSpan === "centerRight"
    function registerMainWindow(): void { if (root.Window.window) controller.registerWindow("main", root.Window.window) }
    Component.onCompleted: Qt.callLater(registerMainWindow)
    Rectangle {
        id: toolbar
        anchors.top: parent.top; width: parent.width
        height: root.showLayoutToolbar ? 34 : 0
        color: DK.Theme.neutralDisabled
        Row {
            anchors.right: parent.right; anchors.rightMargin: 6
            height: parent.height; spacing: 4
            DK.IconButton { height: 32; width: 30; glyph: "◧"; hint: qsTr("切换左侧区域"); onClicked: root.controller.setMetric("leftVisible", !root.showLeft) }
            DK.IconButton { height: 32; width: 30; glyph: "⬒"; hint: qsTr("切换下方区域"); onClicked: root.controller.setMetric("bottomVisible", !root.showBottom) }
            DK.IconButton { height: 32; width: 30; glyph: "◨"; hint: qsTr("切换右侧区域"); onClicked: root.controller.setMetric("rightVisible", !root.showRight) }
            DK.IconButton { height: 32; width: 30; glyph: "☷"; hint: qsTr("工具清单与布局"); onClicked: toolsMenu.popup() }
        }
        Text { x: 12; height: parent.height; text: "WORKBENCH"; color: DK.Theme.neutralTextMuted; font.pixelSize: 10; font.letterSpacing: 2; verticalAlignment: Text.AlignVCenter }
    }
    Item {
        id: workspace
        y: toolbar.height; width: parent.width; height: Math.max(0, parent.height - y)
        visible: !root.maximizedGroup
        DockArea {
            id: leftArea
            width: root.leftSize; height: parent.height - (root.coverLeft ? root.bottomSize : 0)
            visible: root.showLeft
            controller: root.controller; area: "left"
        }
        Item {
            id: center
            x: root.leftSize; y: 0
            width: Math.max(0, parent.width - root.leftSize - root.rightSize)
            height: Math.max(0, parent.height - root.bottomSize)
            clip: true
        }
        DockArea {
            x: parent.width - root.rightSize
            width: root.rightSize; height: parent.height - (root.coverRight ? root.bottomSize : 0)
            visible: root.showRight
            controller: root.controller; area: "right"
        }
        DockArea {
            x: root.coverLeft ? 0 : root.leftSize
            y: parent.height - root.bottomSize
            width: Math.max(0, parent.width - (root.coverLeft ? 0 : root.leftSize) - (root.coverRight ? 0 : root.rightSize))
            height: root.bottomSize; visible: root.showBottom
            controller: root.controller; area: "bottom"
        }
        Repeater {
            model: ["left", "right", "bottom"]
            delegate: Rectangle {
                id: resizeBar
                required property string modelData
                readonly property bool vertical: modelData !== "bottom"
                x: modelData === "left" ? root.leftSize - 2 : modelData === "right" ? workspace.width - root.rightSize - 2 : (root.coverLeft ? 0 : root.leftSize)
                y: vertical ? 0 : workspace.height - root.bottomSize - 2
                width: vertical ? 5 : Math.max(0, workspace.width - (root.coverLeft ? 0 : root.leftSize) - (root.coverRight ? 0 : root.rightSize))
                height: vertical ? workspace.height - ((modelData === "left" ? root.coverLeft : root.coverRight) ? root.bottomSize : 0) : 5
                visible: modelData === "left" ? root.showLeft : modelData === "right" ? root.showRight : root.showBottom
                z: 5
                color: barMouse.containsMouse || barMouse.pressed ? DK.Theme.accentSurface : "transparent"
                MouseArea {
                    id: barMouse
                    anchors.fill: parent; hoverEnabled: true
                    cursorShape: resizeBar.vertical ? Qt.SplitHCursor : Qt.SplitVCursor
                    onPositionChanged: mouse => {
                        if (!pressed) return
                        const p = mapToItem(workspace, mouse.x, mouse.y)
                        if (resizeBar.modelData === "left") root.controller.setMetric("leftWidth", p.x)
                        else if (resizeBar.modelData === "right") root.controller.setMetric("rightWidth", workspace.width - p.x)
                        else root.controller.setMetric("bottomHeight", workspace.height - p.y)
                    }
                }
            }
        }
        Repeater {
            model: ["left", "right", "bottom"]
            delegate: DockDropOverlay {
                required property string modelData
                controller: root.controller; areaTarget: modelData
                x: modelData === "right" ? workspace.width - 18 : 0
                y: modelData === "bottom" ? workspace.height - 18 : 0
                width: modelData === "bottom" ? workspace.width : 18
                height: modelData === "bottom" ? 18 : workspace.height
                z: 100
            }
        }
    }
    Loader {
        x: 0; y: toolbar.height; width: parent.width; height: parent.height - y
        active: root.maximizedGroup.length > 0
        sourceComponent: Component {
            DockSlot {
                controller: root.controller
                node: ({id: root.controller.slotForGroup(root.maximizedGroup), type: "slot"})
                forcedGroup: root.maximizedGroup; area: "bottom"
            }
        }
    }
    Instantiator {
        model: root.controller.floatingIds
        delegate: FloatingToolWindow {
            required property string modelData
            controller: root.controller; hostId: modelData
        }
    }
    DK.Menu {
        id: toolsMenu
        x: Math.max(0, root.width - width - 8); y: toolbar.height
        title: qsTr("工具清单")
        Instantiator {
            model: root.controller.tools
            delegate: DK.MenuItem {
                required property var modelData
                text: modelData.title || modelData.id
                checkable: true
                checked: { root.controller.stateRevision; return !root.controller.isHidden(modelData.id) }
                onTriggered: { if (checked) root.controller.openTool(modelData.id); else root.controller.hideTool(modelData.id) }
            }
            onObjectAdded: (index, object) => toolsMenu.insertItem(index, object)
            onObjectRemoved: (index, object) => toolsMenu.removeItem(object)
        }
        DK.MenuSeparator {}
        DK.MenuItem { text: qsTr("仅图标 / 上图标下文字"); onTriggered: root.controller.setMetric("iconLabels", !root.controller.metric("iconLabels", false)) }
        DK.Menu {
            title: qsTr("底部跨度")
            DK.MenuItem { text: qsTr("仅中央"); onTriggered: root.controller.setMetric("bottomSpan", "center") }
            DK.MenuItem { text: qsTr("中央 + 右侧"); onTriggered: root.controller.setMetric("bottomSpan", "centerRight") }
            DK.MenuItem { text: qsTr("左侧 + 中央"); onTriggered: root.controller.setMetric("bottomSpan", "leftCenter") }
            DK.MenuItem { text: qsTr("全宽"); onTriggered: root.controller.setMetric("bottomSpan", "full") }
        }
        DK.MenuSeparator {}
        DK.MenuItem { text: qsTr("保存布局"); onTriggered: root.controller.save() }
        DK.MenuItem { text: qsTr("恢复已保存布局"); onTriggered: root.controller.load() }
        DK.MenuItem { text: qsTr("恢复默认布局"); onTriggered: root.controller.resetLayout() }
    }
}
