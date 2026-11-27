pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Templates as T
import QtQuick.Window
import Moyu
import Moyu.Design

Rectangle {
    id: root
    objectName: "windowTitleBar"
    signal appearanceRequested()
    implicitHeight: 42
    color: Appearance.topbar

    function activateCommand(id: string): void {
        WorkspaceCommands.executeCommand(id);
        commandPopup.close();
    }

    Rectangle {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        height: 1
        color: Appearance.border
    }

    Row {
        id: leftActions
        anchors.left: parent.left
        anchors.leftMargin: 8
        anchors.verticalCenter: parent.verticalCenter
        height: parent.height
        spacing: 2

        Item {
            width: 34
            height: parent.height
            Text {
                anchors.centerIn: parent
                text: "墨"
                color: Appearance.blue
                font.pixelSize: 19
                font.bold: true
            }
        }
        TitleBarMenuButton {
            id: fileButton
            objectName: "titleFileMenu"
            height: parent.height
            text: "文件"
            menuVisible: fileMenu.visible
            onClicked: fileMenu.open()
        }
        TitleBarMenuButton {
            id: goButton
            objectName: "titleGoMenu"
            height: parent.height
            text: "转到"
            menuVisible: goMenu.visible
            onClicked: goMenu.open()
        }
        TitleBarMenuButton {
            id: viewButton
            objectName: "titleViewMenu"
            height: parent.height
            text: "视图"
            menuVisible: viewMenu.visible
            onClicked: viewMenu.open()
        }
    }

    Row {
        id: commandArea
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.verticalCenter: parent.verticalCenter
        width: Math.min(620, root.width - leftActions.width - rightActions.width - 48)
        height: 30
        spacing: 4

        TitleBarButton {
            id: backButton
            objectName: "titleBackButton"
            width: 30
            height: parent.height
            icon.source: "qrc:/resources/window-bar/returnd.svg"
            hint: "返回"
            enabled: WorkspaceCommands.canGoBack
            onClicked: WorkspaceCommands.goBack()
        }
        Rectangle {
            id: commandBox
            width: commandArea.width - backButton.width - commandArea.spacing
            height: parent.height
            radius: 5
            color: commandField.activeFocus ? Appearance.panelHover : Appearance.panelRaised
            border.color: commandField.activeFocus ? Appearance.blue : Appearance.borderStrong

            Text {
                anchors.left: parent.left
                anchors.leftMargin: 10
                anchors.verticalCenter: parent.verticalCenter
                text: "⌕"
                color: Appearance.muted
                font.pixelSize: 20
            }
            QTextField {
                id: commandField
                objectName: "titleCommandField"
                anchors.fill: parent
                leftPadding: 34
                rightPadding: 60
                topPadding: 0
                bottomPadding: 0
                color: Appearance.text
                placeholderTextColor: Appearance.muted
                placeholderText: AppController.projectTitle + "  ·  " + AppController.moduleTitle
                font.pixelSize: 12
                selectByMouse: true
                background: Item {}
                onActiveFocusChanged: if (activeFocus) commandPopup.open()
                onTextEdited: {
                    WorkspaceCommands.setQuery(text);
                    commandPopup.open();
                }
                Keys.onDownPressed: paletteList.currentIndex = Math.min(
                                        paletteList.count - 1, paletteList.currentIndex + 1)
                Keys.onUpPressed: paletteList.currentIndex = Math.max(0,
                                                                      paletteList.currentIndex - 1)
                Keys.onReturnPressed: {
                    const entry = WorkspaceCommands.results[paletteList.currentIndex];
                    if (entry)
                        root.activateCommand(entry.id);
                }
                Keys.onEscapePressed: commandPopup.close()
            }
            Text {
                anchors.right: parent.right
                anchors.rightMargin: 10
                anchors.verticalCenter: parent.verticalCenter
                text: "Ctrl+K"
                color: Appearance.dim
                font.pixelSize: 10
                visible: !commandField.activeFocus && commandField.text.length === 0
            }
            TapHandler { onTapped: commandPopup.open() }
        }
    }

    Row {
        id: rightActions
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        height: parent.height
        spacing: 1

        TitleBarButton {
            objectName: "toggleAi"
            caption: true
            glyph: "✦"
            hint: AppController.aiVisible ? "收起 AI 协作台" : "打开 AI 协作台"
            selected: AppController.aiVisible
            onClicked: WorkspaceCommands.executeCommand("layout.ai")
        }
        TitleBarButton {
            objectName: "windowMinimizeButton"
            caption: true
            icon.source: "qrc:/resources/window-bar/minimized.svg"
            onClicked: root.Window.window.showMinimized()
        }
        TitleBarButton {
            objectName: "windowMaximizeButton"
            caption: true
            icon.source: root.Window.window && root.Window.window.visibility === Window.Maximized
                         ? "qrc:/resources/window-bar/restored.svg"
                         : "qrc:/resources/window-bar/maximized.svg"
            onClicked: {
                if (root.Window.window.visibility === Window.Maximized)
                    root.Window.window.showNormal();
                else
                    root.Window.window.showMaximized();
            }
        }
        TitleBarButton {
            objectName: "windowCloseButton"
            caption: true
            danger: true
            icon.source: "qrc:/resources/window-bar/closed.svg"
            onClicked: root.Window.window.close()
        }
    }

    QMenu {
        id: fileMenu
        objectName: "titleFilePopup"
        parent: root
        x: fileButton.x + leftActions.x
        y: root.height
        width: 178
        QMenuItem { text: "新建项目"; onTriggered: root.activateCommand("action.newProject") }
        QMenuItem { text: "项目工作台"; onTriggered: root.activateCommand("nav.project") }
    }
    QMenu {
        id: goMenu
        objectName: "titleGoPopup"
        parent: root
        x: goButton.x + leftActions.x
        y: root.height
        width: 178
        QMenuItem { text: "项目"; onTriggered: root.activateCommand("nav.project") }
        QMenuItem { text: "设定"; onTriggered: root.activateCommand("nav.setting") }
        QMenuItem { text: "大纲"; onTriggered: root.activateCommand("nav.outline") }
        QMenuItem { text: "章节"; onTriggered: root.activateCommand("nav.chapter") }
        QMenuItem { text: "审阅"; onTriggered: root.activateCommand("nav.review") }
    }
    QMenu {
        id: viewMenu
        objectName: "titleViewPopup"
        parent: root
        x: viewButton.x + leftActions.x
        y: root.height
        width: 190
        QMenuItem {
            text: "侧边栏"
            checkable: true
            checked: AppController.railVisible
            onTriggered: root.activateCommand("layout.sidebar")
        }
        QMenuItem {
            text: "AI 协作台"
            checkable: true
            checked: AppController.aiVisible
            onTriggered: root.activateCommand("layout.ai")
        }
        QMenuSeparator { }
        QMenuItem {
            objectName: "openAppearanceSettings"
            text: "外观设置"
            onTriggered: root.appearanceRequested()
        }
    }

    QPopup {
        id: commandPopup
        objectName: "titleCommandPopup"
        parent: root
        x: commandArea.x + backButton.width + commandArea.spacing
        y: root.height + 4
        width: commandBox.width
        height: Math.min(360, Math.max(52, paletteList.count * 44 + 12))
        padding: 6
        focus: false
        closePolicy: T.Popup.CloseOnEscape | T.Popup.CloseOnPressOutside
        onClosed: {
            commandField.text = "";
            WorkspaceCommands.setQuery("");
        }
        contentItem: Item {
            ListView {
                id: paletteList
                anchors.fill: parent
                clip: true
                currentIndex: 0
                model: WorkspaceCommands.results
                delegate: Rectangle {
                    id: resultRow
                    required property var modelData
                    required property int index
                    width: ListView.view.width
                    height: 44
                    radius: 4
                    color: paletteList.currentIndex === index ? Appearance.selection : "transparent"
                    Text {
                        anchors.left: parent.left
                        anchors.leftMargin: 10
                        anchors.top: parent.top
                        anchors.topMargin: 5
                        text: resultRow.modelData.title
                        color: Appearance.text
                        font.pixelSize: 12
                    }
                    Text {
                        anchors.left: parent.left
                        anchors.leftMargin: 10
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: 5
                        text: resultRow.modelData.detail
                        color: Appearance.muted
                        font.pixelSize: 10
                    }
                    HoverHandler { onHoveredChanged: if (hovered) paletteList.currentIndex = resultRow.index }
                    TapHandler { onTapped: root.activateCommand(resultRow.modelData.id) }
                }
            }
            Text {
                anchors.centerIn: parent
                visible: paletteList.count === 0
                text: "没有匹配的命令"
                color: Appearance.muted
                font.pixelSize: 12
            }
        }
    }

    Connections {
        target: WorkspaceCommands
        function onResultsChanged(): void { paletteList.currentIndex = 0; }
    }
    Shortcut {
        sequences: ["Ctrl+K", "Ctrl+P"]
        context: Qt.ApplicationShortcut
        onActivated: {
            commandField.forceActiveFocus();
            commandPopup.open();
        }
    }
}
