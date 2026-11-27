import QtQuick
import QtQuick.Templates as T
import Moyu
import Moyu.Design

T.Button {
    id: root

    objectName: "projectMenuButton"
    implicitWidth: 32
    implicitHeight: 35
    hoverEnabled: true
    text: "..."
    onClicked: projectMenu.open()

    QToolTip {
        parent: root
        visible: root.hovered
        text: "项目工具"
    }

    contentItem: Text {
        text: root.text
        color: Appearance.muted
        font.pixelSize: 14
        font.bold: true
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
    }

    background: Rectangle {
        radius: Appearance.controlRadius
        color: root.hovered || projectMenu.visible ? Appearance.panelHover : Appearance.panel
    }

    QMenu {
        id: projectMenu
        parent: root
        x: root.width - width
        y: root.height

        QMenuItem {
            objectName: "archiveProjectAction"
            text: "归档项目"
            onTriggered: AppController.requestConfirm("archive-project", AppController.currentProjectId)
        }
        QMenuItem {
            objectName: "deleteProjectAction"
            text: "删除项目"
            onTriggered: AppController.requestConfirm("delete-project", AppController.currentProjectId)
        }
        QMenuSeparator { visible: AppController.archivedProjects.length > 0 }
        QMenu {
            title: "已归档项目"
            visible: AppController.archivedProjects.length > 0
            Repeater {
                model: AppController.archivedProjects
                delegate: QMenuItem {
                    required property var modelData
                    text: "恢复：" + modelData.title
                    onTriggered: AppController.restoreProject(modelData.id)
                }
            }
        }
    }
}
