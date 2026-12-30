pragma ComponentBehavior: Bound
import QtQuick

FocusScope {
    id: root
    property string title: ""
    property string itemId: ""
    property string itemKind: "view"
    property bool collapsible: true
    property bool collapsed: false
    property var actions: []
    property var hiddenActionIds: []
    property bool draggable: true
    property bool alwaysShowActions: false
    signal toggleRequested()
    signal actionTriggered(string actionId)
    signal hiddenActionsChanged(var actionIds)
    signal dragRequested(Item source, string kind, string itemId)
    implicitHeight: 31
    activeFocusOnTab: true
    Rectangle {
        anchors.fill: parent
        color: root.activeFocus ? Theme.neutralHover : "transparent"
    }
    HoverHandler { id: headerHover }
    MouseArea {
        id: titleMouse
        objectName: "title-drag-" + root.itemId
        anchors.left: parent.left; anchors.top: parent.top; anchors.bottom: parent.bottom
        anchors.right: actionBar.left
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        property point pressPoint
        property bool started: false
        onPressed: mouse => { pressPoint = Qt.point(mouse.x, mouse.y); started = false; root.forceActiveFocus() }
        onPositionChanged: mouse => {
            if (!pressed || started || !root.draggable || !(mouse.buttons & Qt.LeftButton)) return
            if (Math.abs(mouse.x - pressPoint.x) + Math.abs(mouse.y - pressPoint.y) > 12) {
                started = true
                root.dragRequested(root, root.itemKind, root.itemId)
            }
        }
        onClicked: mouse => {
            if (started) return
            if (mouse.button === Qt.RightButton) contextMenu.popup()
            else if (root.collapsible) root.toggleRequested()
        }
        onDoubleClicked: mouse => { if (!root.collapsible && !started) root.actionTriggered("@maximize") }
    }
    Text {
        x: 7; width: 15; height: parent.height
        text: root.collapsed ? "›" : "⌄"
        visible: root.collapsible
        color: Theme.neutralTextMuted
        font.pixelSize: 17
        verticalAlignment: Text.AlignVCenter
    }
    Text {
        x: root.collapsible ? 25 : 12
        width: Math.max(0, actionBar.x - x - 4)
        height: parent.height
        text: root.title
        color: Theme.neutralText
        font.pixelSize: 12
        font.weight: root.collapsible ? Font.DemiBold : Font.Medium
        elide: Text.ElideRight
        verticalAlignment: Text.AlignVCenter
    }
    ActionBar {
        id: actionBar
        anchors.right: parent.right; anchors.rightMargin: 3
        anchors.verticalCenter: parent.verticalCenter
        width: Math.min(implicitWidth, Math.max(28, root.width * 0.56))
        actions: root.actions
        hiddenActionIds: root.hiddenActionIds
        reveal: root.alwaysShowActions || headerHover.hovered || root.activeFocus
        onTriggered: id => root.actionTriggered(id)
        onHiddenActionsChanged: ids => root.hiddenActionsChanged(ids)
    }
    Menu {
        id: contextMenu
        Repeater {
            model: root.actions
            delegate: MenuItem {
                required property var modelData
                text: modelData.text || modelData.id
                enabled: modelData.enabled !== false
                onTriggered: root.actionTriggered(modelData.id)
            }
        }
    }
    Keys.onSpacePressed: event => { if (root.collapsible) root.toggleRequested(); event.accepted = true }
    Keys.onReturnPressed: event => { if (root.collapsible) root.toggleRequested(); event.accepted = true }
    Keys.onMenuPressed: contextMenu.popup()
}
