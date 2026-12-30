pragma ComponentBehavior: Bound
import QtQuick
import DesignKit as DK

Item {
    id: root
    property var controller
    property string slotId: ""
    property string areaTarget: ""
    property var indexAt: null
    property string mode: "merge"
    property real pointerY: 0
    DropArea {
        id: dropArea
        anchors.fill: parent
        keys: ["application/x-workbenchkit-tool"]
        onPositionChanged: drag => {
            root.pointerY = drag.y
            if (root.areaTarget) root.mode = "area:" + root.areaTarget
            else if (drag.y < 34) root.mode = "slot"
            else if (drag.x < width * 0.2) root.mode = "left"
            else if (drag.x > width * 0.8) root.mode = "right"
            else if (drag.y < height * 0.23) root.mode = "top"
            else if (drag.y > height * 0.8) root.mode = "bottom"
            else root.mode = "merge"
        }
        onDropped: drop => {
            const payload = drop.getDataAsString("application/x-workbenchkit-tool")
            const index = root.indexAt && root.mode === "merge" ? root.indexAt(drop.y) : -1
            if (root.controller.dropPayload(payload, root.slotId, root.mode, index)) drop.accept(Qt.MoveAction)
        }
    }
    Rectangle {
        visible: dropArea.containsDrag
        x: root.mode === "right" ? parent.width / 2 : 0
        y: root.mode === "bottom" ? parent.height / 2 : 0
        width: root.mode === "left" || root.mode === "right" ? parent.width / 2 : parent.width
        height: root.mode === "top" || root.mode === "bottom" ? parent.height / 2 : parent.height
        color: Qt.alpha(DK.Theme.accentSurface, 0.17)
        border.color: DK.Theme.accentSurface; border.width: 2
        radius: DK.Theme.controlRadius
        Text {
            anchors.centerIn: parent
            color: DK.Theme.accentSurface; font.pixelSize: 13
            text: root.mode.startsWith("area:") ? qsTr("停靠至此区域")
                : root.mode === "slot" ? qsTr("加入工具组入口")
                : root.mode === "merge" ? qsTr("合并 / 插入工具视图") : qsTr("拆分到此处")
        }
        Rectangle {
            visible: root.mode === "merge"
            x: 4; width: parent.width - 8; height: 2
            y: Math.max(2, Math.min(parent.height - 4, root.pointerY))
            color: DK.Theme.accentSurface
        }
    }
}
