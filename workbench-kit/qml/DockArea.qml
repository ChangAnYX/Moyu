pragma ComponentBehavior: Bound
import QtQuick
import DesignKit as DK

Rectangle {
    id: root
    required property var controller
    property string area: "left"
    property string hostId: "main"
    readonly property var node: { controller.layout; return controller.rootNode(area, hostId) }
    color: DK.Theme.neutralSurface
    border.color: DK.Theme.neutralBorder
    DockLayoutNode { anchors.fill: parent; anchors.margins: 1; controller: root.controller; node: root.node; area: root.area; hostId: root.hostId }
    Text {
        anchors.centerIn: parent
        visible: !root.node.type
        text: qsTr("将工具拖到这里")
        color: DK.Theme.neutralTextMuted; font.pixelSize: 12
    }
    DockDropOverlay { anchors.fill: parent; visible: !root.node.type; controller: root.controller; areaTarget: root.area }
}
