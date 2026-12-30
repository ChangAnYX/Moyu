pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls as QQC
import DesignKit as DK

QQC.ApplicationWindow {
    id: root
    required property var controller
    required property string hostId
    readonly property var info: { controller.layout; return controller.hostInfo(hostId) }
    readonly property string maximizedGroup: { controller.stateRevision; return controller.maximized(hostId) }
    visible: { controller.stateRevision; controller.layout; return controller.hostVisible(hostId) }
    title: qsTr("工具窗口 · WorkbenchKit")
    minimumWidth: 240; minimumHeight: 180
    color: DK.Theme.neutralSurface
    Component.onCompleted: {
        x = info.x || 100; y = info.y || 100
        width = info.width || 460; height = info.height || 520
        controller.registerWindow(hostId, root)
    }
    onClosing: close => { close.accepted = false; root.controller.hideHost(root.hostId) }
    onXChanged: geometryTimer.restart()
    onYChanged: geometryTimer.restart()
    onWidthChanged: geometryTimer.restart()
    onHeightChanged: geometryTimer.restart()
    Timer {
        id: geometryTimer
        interval: 120
        onTriggered: root.controller.setHostGeometry(root.hostId, root.x, root.y, root.width, root.height)
    }
    DockLayoutNode {
        anchors.fill: parent
        visible: !root.maximizedGroup
        controller: root.controller
        node: root.info.root || ({})
        area: "bottom"; hostId: root.hostId
    }
    Loader {
        anchors.fill: parent
        active: root.maximizedGroup.length > 0
        sourceComponent: Component {
            DockSlot {
                controller: root.controller
                node: ({id: root.controller.slotForGroup(root.maximizedGroup), type: "slot"})
                forcedGroup: root.maximizedGroup; area: "bottom"; hostId: root.hostId
            }
        }
    }
}
