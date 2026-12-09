import QtQuick
import DesignKit as DK

DK.ToolButton {
    id: root
    candidateCMD: [
        { id: "archive", icon: "package", text: qsTr("归档") },
        { id: "delete", icon: "delete", text: qsTr("删除") }
    ]

    signal archiveTriggered()
    signal deleteTriggered()

    onCommandTriggered: (commandId) => {
        if (commandId === "archive")
            root.archiveTriggered()
        else if (commandId === "delete")
            root.deleteTriggered()
    }
}
