pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls as QQC
import QtQuick.Window
import MoyuApp
import DesignKit as DK

Rectangle {
    id: root
    objectName: "windowTitleBar"
    signal appearanceRequested()
    implicitHeight: 42
    color: DK.Theme.topbar

    function activateCommand(id: string): void {
        WorkspaceCommands.executeCommand(id);
        commandPopup.close();
    }

    // Rectangle {
    //     anchors.left: parent.left
    //     anchors.right: parent.right
    //     anchors.bottom: parent.bottom
    //     height: 1
    //     color: DK.Theme.border
    // }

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
                color: DK.Theme.blue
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

        DK.IconButton {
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
            color: commandField.activeFocus ? DK.Theme.panelHover : DK.Theme.panelRaised
            border.color: commandField.activeFocus ? DK.Theme.blue : DK.Theme.borderStrong

            Text {
                anchors.left: parent.left
                anchors.leftMargin: 10
                anchors.verticalCenter: parent.verticalCenter
                text: "⌕"
                color: DK.Theme.muted
                font.pixelSize: 20
            }
            DK.TextField {
                id: commandField
                objectName: "titleCommandField"
                anchors.fill: parent
                leftPadding: 34
                rightPadding: 60
                topPadding: 0
                bottomPadding: 0
                color: DK.Theme.text
                placeholderTextColor: DK.Theme.muted
                placeholderText: AppController.module === "ideas" ? "全局收件箱  ·  灵感"
                                 : AppController.projectTitle + "  ·  " + AppController.moduleTitle
                font.pixelSize: 12
                selectByMouse: true
                background: Item {}
                onActiveFocusChanged: if (activeFocus) commandPopup.open()
                onTextEdited: {
                    WorkspaceCommands.setQuery(text);
                    commandPopup.open();
                }
                Keys.onDownPressed: commandPopup.moveSelection(1)
                Keys.onUpPressed: commandPopup.moveSelection(-1)
                Keys.onReturnPressed: {
                    const entry = commandPopup.selectedEntry();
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
                color: DK.Theme.dim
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

        DK.IconButton {
            objectName: "toggleAi"
            caption: true
            glyph: "✦"
            hint: AppController.aiVisible ? "收起 AI 协作台" : "打开 AI 协作台"
            selected: AppController.aiVisible
            onClicked: WorkspaceCommands.executeCommand("layout.ai")
        }
        DK.IconButton {
            objectName: "windowMinimizeButton"
            caption: true
            icon.source: "qrc:/resources/window-bar/minimized.svg"
            onClicked: root.Window.window.showMinimized()
        }
        DK.IconButton {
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
        DK.IconButton {
            objectName: "windowCloseButton"
            caption: true
            danger: true
            icon.source: "qrc:/resources/window-bar/closed.svg"
            onClicked: root.Window.window.close()
        }
    }

    DK.Menu {
        id: fileMenu
        objectName: "titleFilePopup"
        parent: root
        x: fileButton.x + leftActions.x
        y: root.height
        width: 178
        DK.MenuItem { text: "新建项目"; onTriggered: root.activateCommand("action.newProject") }
        DK.MenuItem { text: "项目工作台"; onTriggered: root.activateCommand("nav.project") }
    }
    DK.Menu {
        id: goMenu
        objectName: "titleGoPopup"
        parent: root
        x: goButton.x + leftActions.x
        y: root.height
        width: 178
        DK.MenuItem { text: "项目"; onTriggered: root.activateCommand("nav.project") }
        DK.MenuItem { text: "项目"; onTriggered: root.activateCommand("nav.project") }
        DK.MenuItem { text: "大纲"; onTriggered: root.activateCommand("nav.outline") }
        DK.MenuItem { text: "灵感收件箱"; onTriggered: root.activateCommand("nav.ideas") }
        DK.MenuItem { text: "章节"; onTriggered: root.activateCommand("nav.chapter") }
        DK.MenuItem { text: "章节"; onTriggered: root.activateCommand("nav.chapter") }
    }
    DK.Menu {
        id: viewMenu
        objectName: "titleViewPopup"
        parent: root
        x: viewButton.x + leftActions.x
        y: root.height
        width: 190
        DK.MenuItem {
            text: "侧边栏"
            checkable: true
            checked: AppController.railVisible
            onTriggered: root.activateCommand("layout.sidebar")
        }
        DK.MenuItem {
            text: "AI 协作台"
            checkable: true
            checked: AppController.aiVisible
            onTriggered: root.activateCommand("layout.ai")
        }
        DK.MenuSeparator { }
        DK.MenuItem {
            objectName: "openAppearanceSettings"
            text: "外观设置"
            onTriggered: root.appearanceRequested()
        }
    }

    DK.CommandPalette {
        id: commandPopup
        objectName: "titleCommandPopup"
        parent: root
        x: commandArea.x + backButton.width + commandArea.spacing
        y: root.height + 4
        width: commandBox.width
        height: Math.min(360, Math.max(52, count * 44 + 12))
        model: WorkspaceCommands.results
        onActivated: entry => root.activateCommand(entry.id)
        onClosed: {
            commandField.text = "";
            WorkspaceCommands.setQuery("");
        }
    }

    Connections {
        target: WorkspaceCommands
        function onResultsChanged(): void { commandPopup.currentIndex = 0; }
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

