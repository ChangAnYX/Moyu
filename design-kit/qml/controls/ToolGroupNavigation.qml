pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls as QQC

Rectangle {
    id: root
    property var model: []
    property string currentId: ""
    property bool showLabels: false
    signal activated(string groupId)
    signal dragRequested(Item source, string kind, string itemId)
    implicitWidth: showLabels ? 70 : 46
    color: Theme.neutralDisabled
    readonly property int rowHeight: showLabels ? 64 : 48
    readonly property int selectedIndex: model.findIndex(g => g.id === currentId)
    Flickable {
        id: flick
        anchors.fill: parent
        contentHeight: entries.height; contentWidth: width
        boundsBehavior: Flickable.StopAtBounds
        clip: true
        QQC.ScrollBar.vertical: ScrollBar {}
        Column {
            id: entries
            width: flick.width
            Repeater {
                model: root.model
                delegate: FocusScope {
                    id: entry
                    required property var modelData
                    width: entries.width; height: root.rowHeight
                    activeFocusOnTab: true
                    readonly property bool selected: root.currentId === modelData.id
                    Rectangle {
                        anchors.fill: parent; anchors.margins: 5
                        radius: Theme.controlRadius
                        color: hover.hovered || entry.activeFocus ? Theme.neutralHover : "transparent"
                    }
                    Icon {
                        x: 0; y: root.showLabels ? 8 : 0
                        width: parent.width; height: root.showLabels ? 26 : parent.height
                        name: entry.modelData.icon || "document"
                        size: 22
                        color: entry.selected ? Theme.accentSurface : Theme.neutralTextMuted
                    }
                    Text {
                        visible: root.showLabels
                        x: 3; y: 37; width: parent.width - 6
                        text: entry.modelData.title || entry.modelData.id
                        color: entry.selected ? Theme.neutralText : Theme.neutralTextMuted
                        font.pixelSize: 10; elide: Text.ElideRight
                        horizontalAlignment: Text.AlignHCenter
                    }
                    HoverHandler { id: hover }
                    MouseArea {
                        anchors.fill: parent
                        property point down
                        property bool started: false
                        onPressed: mouse => { down = Qt.point(mouse.x, mouse.y); started = false; entry.forceActiveFocus() }
                        onPositionChanged: mouse => {
                            if (pressed && !started && Math.abs(mouse.x - down.x) + Math.abs(mouse.y - down.y) > 12) {
                                started = true; root.dragRequested(entry, "group", entry.modelData.id)
                            }
                        }
                        onClicked: if (!started) root.activated(entry.modelData.id)
                    }
                    ToolTip { parent: entry; visible: hover.hovered && !root.showLabels; text: entry.modelData.title || ""; delay: 500 }
                    Keys.onSpacePressed: root.activated(entry.modelData.id)
                    Keys.onReturnPressed: root.activated(entry.modelData.id)
                }
            }
        }
        Rectangle {
            id: indicator
            visible: root.selectedIndex >= 0
            x: 0; width: 3; radius: 1.5
            color: Theme.accentSurface
            readonly property real targetY: root.selectedIndex * root.rowHeight + 8
            property real topEdge: targetY
            property real bottomEdge: targetY + root.rowHeight - 16
            y: topEdge; height: Math.max(3, bottomEdge - topEdge)
            Behavior on topEdge { NumberAnimation { duration: Theme.motionSlow; easing.type: Easing.InOutCubic } }
            Behavior on bottomEdge { NumberAnimation { duration: Theme.motionNormal; easing.type: Easing.OutCubic } }
        }
    }
}
