import QtQuick
import QtQuick.Templates as T
import QtQuick.Layouts
import Moyu
import Moyu.Design

Rectangle {
    id: root
    objectName: "leftSideBar"
    required property string activeModule
    required property int activeIndex
    property bool compact: false
    signal moduleSelected(string module)
    signal projectSelected(string id)
    signal expandRequested()

    clip: true
    color: Appearance.sidebar
    border.color: Appearance.border

    ColumnLayout {
        anchors.fill: parent
        anchors.leftMargin: 11
        anchors.rightMargin: 11
        anchors.topMargin: 14
        anchors.bottomMargin: 14
        spacing: 7

        Text {
            text: "当前项目"
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            color: Appearance.dim
            font.pixelSize: 11
            opacity: root.compact ? 0 : 1
            Behavior on opacity { NumberAnimation { duration: 120 } }
        }
        Item {
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            Layout.preferredHeight: 40
            RowLayout {
                anchors.fill: parent
                visible: !root.compact
                spacing: Appearance.microSpacing
                QComboBox {
                    id: projectPicker
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    model: AppController.projects()
                    textRole: "title"
                    valueRole: "itemId"
                    currentIndex: AppController.currentProjectIndex
                    onActivated: root.projectSelected(currentValue)
                }
                ProjectMenuTrigger {
                    Layout.preferredWidth: 32
                    Layout.fillHeight: true
                }
            }
            Rectangle {
                anchors.centerIn: parent
                width: 38
                height: 38
                radius: Appearance.controlRadius
                visible: root.compact
                color: compactProjectHover.hovered ? Appearance.panelHover : Appearance.panel
                border.color: Appearance.border
                Text {
                    anchors.centerIn: parent
                    text: "书"
                    color: Appearance.blue
                    font.pixelSize: 14
                    font.bold: true
                }
                HoverHandler { id: compactProjectHover }
                TapHandler { onTapped: root.expandRequested() }
            }
        }
        Text {
            text: "创作流程  /  WORKFLOW"
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            color: Appearance.dim
            font.pixelSize: 10
            font.letterSpacing: 1.1
            opacity: root.compact ? 0 : 1
            Behavior on opacity { NumberAnimation { duration: 120 } }
        }

        Item {
            id: navSlot
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            Layout.preferredHeight: 234
            clip: true

            ListModel {
                id: navModel
                ListElement { moduleId: "project"; navNumber: "01"; navTitle: "项目" }
                ListElement { moduleId: "setting"; navNumber: "02"; navTitle: "设定" }
                ListElement { moduleId: "outline"; navNumber: "03"; navTitle: "大纲" }
                ListElement { moduleId: "chapter"; navNumber: "04"; navTitle: "章节" }
                ListElement { moduleId: "review"; navNumber: "05"; navTitle: "审阅" }
            }

            Column {
                anchors.fill: parent
                spacing: 6
                Repeater {
                    model: navModel
                    delegate: Rectangle {
                        id: navDelegate
                        objectName: "sidebar-nav-" + moduleId
                        required property int index
                        required property string moduleId
                        required property string navNumber
                        required property string navTitle
                        readonly property bool selected: root.activeModule === moduleId

                        width: Math.max(0, root.width - 22)
                        height: 42
                        radius: 9
                        color: selected ? Appearance.panelHover : "transparent"
                        scale: navTap.pressed ? 0.97 : 1
                        Behavior on color { ColorAnimation { duration: 120 } }
                        Behavior on scale { NumberAnimation { duration: 90; easing.type: Easing.OutCubic } }

                        Rectangle {
                            anchors.fill: parent
                            radius: parent.radius
                            color: Appearance.panelHover
                            opacity: navHover.hovered && !navDelegate.selected ? 0.65 : 0
                            Behavior on opacity { NumberAnimation { duration: 100 } }
                        }
                        Text {
                            x: root.compact ? 0 : 12
                            width: root.compact ? navDelegate.width : 26
                            height: parent.height
                            text: navDelegate.navNumber
                            color: navDelegate.selected ? Appearance.blue : Appearance.dim
                            font.pixelSize: 10
                            horizontalAlignment: root.compact ? Text.AlignHCenter : Text.AlignLeft
                            verticalAlignment: Text.AlignVCenter
                        }
                        Text {
                            x: 48
                            width: Math.max(0, parent.width - x - 12)
                            height: parent.height
                            text: navDelegate.navTitle
                            color: navDelegate.selected ? Appearance.text : Appearance.muted
                            font.pixelSize: 13
                            font.weight: navDelegate.selected ? Font.DemiBold : Font.Normal
                            verticalAlignment: Text.AlignVCenter
                            opacity: root.compact ? 0 : 1
                            visible: opacity > 0
                            Behavior on opacity { NumberAnimation { duration: 120 } }
                        }
                        HoverHandler { id: navHover }
                        TapHandler {
                            id: navTap
                            onTapped: root.moduleSelected(navDelegate.moduleId)
                        }
                    }
                }
            }

            Rectangle {
                id: selectionBar
                objectName: "sidebarSelectionIndicator"
                z: 2
                x: 0
                y: topEdge
                width: 3
                height: Math.max(0, bottomEdge - topEdge)
                radius: 2
                color: Appearance.blue
                property real topEdge: 10
                property real bottomEdge: topEdge + 22
                property real targetY: topEdge

                Component.onCompleted: {
                    topEdge = root.activeIndex * 48 + 10;
                    bottomEdge = topEdge + 22;
                }

                function slideTo(index: int): void {
                    const nextY = index * 48 + 10;
                    if (Math.abs(nextY - topEdge) < 0.5)
                        return;
                    targetY = nextY;
                    moveDown.stop();
                    moveUp.stop();
                    if (nextY > topEdge)
                        moveDown.start();
                    else
                        moveUp.start();
                }

                ParallelAnimation {
                    id: moveDown
                    NumberAnimation {
                        target: selectionBar
                        property: "bottomEdge"
                        to: selectionBar.targetY + 22
                        duration: 280
                        easing.type: Easing.OutCubic
                    }
                    NumberAnimation {
                        target: selectionBar
                        property: "topEdge"
                        to: selectionBar.targetY
                        duration: 280
                        easing.type: Easing.InOutCubic
                    }
                }
                ParallelAnimation {
                    id: moveUp
                    NumberAnimation {
                        target: selectionBar
                        property: "topEdge"
                        to: selectionBar.targetY
                        duration: 280
                        easing.type: Easing.OutCubic
                    }
                    NumberAnimation {
                        target: selectionBar
                        property: "bottomEdge"
                        to: selectionBar.targetY + 22
                        duration: 280
                        easing.type: Easing.InOutCubic
                    }
                }
            }
        }

        Item { Layout.fillHeight: true }
        QButton {
            objectName: "toggleRail"
            Layout.fillWidth: true
            text: root.compact ? "»" : "«  收起侧边栏"
            compact: true
            onClicked: AppController.railVisible = !AppController.railVisible
        }
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 1
            color: Appearance.border
        }
        Item {
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            Layout.preferredHeight: 28
            Rectangle {
                x: root.compact ? Math.max(0, (parent.width - width) / 2) : 0
                anchors.verticalCenter: parent.verticalCenter
                width: 8
                height: 8
                radius: 4
                color: Appearance.mint
            }
            Text {
                x: 16
                width: Math.max(0, parent.width - 16)
                anchors.verticalCenter: parent.verticalCenter
                text: "本地原型 · 内容保存在此应用\nAI 为模拟生成，需要手动确认"
                color: Appearance.muted
                font.pixelSize: 9
                wrapMode: Text.Wrap
                opacity: root.compact ? 0 : 1
                visible: !root.compact && root.width >= 180
                Behavior on opacity { NumberAnimation { duration: 120 } }
            }
        }
    }

    onActiveIndexChanged: selectionBar.slideTo(activeIndex)
}
