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
    signal welcomeRequested()
    signal projectSelected(string id)
    signal newProjectRequested()
    signal inboxRequested()
    signal workspaceRequested()
    property bool welcomeVisible: false
    property bool inboxVisible: false
    implicitHeight: 42
    color: AppTheme.topbar

    component MenuButton: DK.Button {
        id: menuButton
        property bool menuVisible: false

        width: 50
        hoverEnabled: true
        contentItem: Text {
            text: menuButton.text
            color: AppTheme.muted
            font.pixelSize: 11
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
        }
        background: Rectangle {
            radius: 0
            color: menuButton.hovered || menuButton.menuVisible ? AppTheme.panelHover : "transparent"
        }
    }

    component TitleActionButton: DK.IconButton {
        id: actionButton
        implicitWidth: 46
        implicitHeight: 42
        iconSize: 16
        background: Rectangle {
            radius: 0
            color: actionButton.down || actionButton.hovered ? AppTheme.panelHover
                 : actionButton.selected ? AppTheme.blueWash : "transparent"
        }
    }

    function activateCommand(id: string): void {
        if (id === "action.newProject") {
            newProjectRequested();
            commandPopup.close();
            return;
        }
        if (id === "nav.ideas") {
            inboxRequested();
            commandPopup.close();
            return;
        }
        if (welcomeVisible && id.startsWith("nav."))
            workspaceRequested();
        WorkspaceCommands.executeCommand(id);
        commandPopup.close();
    }

    // Rectangle {
    //     anchors.left: parent.left
    //     anchors.right: parent.right
    //     anchors.bottom: parent.bottom
    //     height: 1
    //     color: AppTheme.border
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
                text: qsTr("墨")
                color: AppTheme.blue
                font.pixelSize: 19
                font.bold: true
            }
        }
        MenuButton {
            id: fileButton
            objectName: "titleFileMenu"
            height: parent.height
            text: qsTr("文件")
            menuVisible: fileMenu.visible
            onClicked: fileMenu.open()
        }
        MenuButton {
            id: goButton
            objectName: "titleGoMenu"
            height: parent.height
            text: qsTr("转到")
            menuVisible: goMenu.visible
            onClicked: goMenu.open()
        }
        MenuButton {
            id: viewButton
            objectName: "titleViewMenu"
            height: parent.height
            text: qsTr("视图")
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

        TitleActionButton {
            id: backButton
            objectName: "titleBackButton"
            width: 30
            height: parent.height
            iconSize: 16
            iconName: "chevronLeftMed"
            hint: qsTr("返回")
            enabled: !root.welcomeVisible && !root.inboxVisible && WorkspaceCommands.canGoBack
            onClicked: WorkspaceCommands.goBack()
            background: Rectangle {
                radius: 5
                color: backButton.down || backButton.hovered ? AppTheme.panelHover
                                 : backButton.selected ? AppTheme.blueWash : "transparent"
            }
        }

        Rectangle {
            id: commandBox
            width: commandArea.width - backButton.width - commandArea.spacing
            height: parent.height
            radius: 5
            color: commandField.activeFocus ? AppTheme.panelHover : AppTheme.panelRaised
            border.color: commandField.activeFocus ? AppTheme.blue : AppTheme.borderStrong

            Text {
                anchors.left: parent.left
                anchors.leftMargin: 10
                anchors.verticalCenter: parent.verticalCenter
                text: qsTr("⌕")
                color: AppTheme.muted
                font.pixelSize: 20
            }
            QQC.TextField {
                id: commandField
                objectName: "titleCommandField"
                anchors.fill: parent
                leftPadding: 34
                rightPadding: 60
                topPadding: 0
                bottomPadding: 0
                color: AppTheme.text
                placeholderTextColor: AppTheme.muted
                placeholderText: root.inboxVisible ? qsTr("灵感收件箱  ·  搜索命令")
                                 : root.welcomeVisible ? qsTr("欢迎页  ·  搜索命令")
                                 : AppController.module === "ideas" ? "全局收件箱  ·  灵感"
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
                text: qsTr("Ctrl+K")
                color: AppTheme.dim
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

        TitleActionButton {
            objectName: "toggleAi"
            iconName: "chatSparkle"
            hint: AppController.aiVisible ? qsTr("收起 AI 协作台") : qsTr("打开 AI 协作台")
            selected: AppController.aiVisible
            visible: !root.welcomeVisible && !root.inboxVisible
            onClicked: WorkspaceCommands.executeCommand("layout.ai")
        }
        TitleActionButton {
            objectName: "windowMinimizeButton"
            iconName: "chromeMinimize"
            onClicked: root.Window.window.showMinimized()
        }
        TitleActionButton {
            objectName: "windowMaximizeButton"
            iconName: root.Window.window && root.Window.window.visibility === Window.Maximized
                      ? "chromeRestore" : "chromeMaximize"
            onClicked: {
                if (root.Window.window.visibility === Window.Maximized)
                    root.Window.window.showNormal();
                else
                    root.Window.window.showMaximized();
            }
        }
        TitleActionButton {
            id: closeButton
            objectName: "windowCloseButton"
            iconName: "chromeClose"
            background: Rectangle {
                radius: 0
                color: closeButton.down || closeButton.hovered ? AppTheme.danger : "transparent"
            }
            onClicked: root.Window.window.close()
        }
    }

    DK.Menu {
        id: fileMenu
        objectName: "titleFilePopup"
        parent: root
        x: fileButton.x + leftActions.x
        y: root.height
        width: 220
        DK.MenuItem {
            objectName: "titleWelcomeMenuItem"
            text: qsTr("欢迎页")
            enabled: !root.welcomeVisible || root.inboxVisible
            onTriggered: root.welcomeRequested()
        }
        DK.MenuItem { text: qsTr("新建作品"); onTriggered: root.newProjectRequested() }
        DK.MenuItem { text: qsTr("灵感收件箱"); onTriggered: root.inboxRequested() }
        DK.MenuSeparator { }
        DK.MenuItem { text: qsTr("切换作品"); enabled: false }
        Repeater {
            model: AppController.projects()
            delegate: DK.MenuItem {
                required property string itemId
                required property string title
                objectName: "titleSwitchProject-" + itemId
                text: title
                checkable: true
                checked: itemId === AppController.currentProjectId
                onTriggered: root.projectSelected(itemId)
            }
        }
    }
    DK.Menu {
        id: goMenu
        objectName: "titleGoPopup"
        parent: root
        x: goButton.x + leftActions.x
        y: root.height
        width: 178
        DK.MenuItem { text: qsTr("项目"); onTriggered: root.activateCommand("nav.project") }
        DK.MenuItem { text: qsTr("设定"); onTriggered: root.activateCommand("nav.setting") }
        DK.MenuItem { text: qsTr("大纲"); onTriggered: root.activateCommand("nav.outline") }
        DK.MenuItem { text: qsTr("章节"); onTriggered: root.activateCommand("nav.chapter") }
        DK.MenuItem { text: qsTr("审阅"); onTriggered: root.activateCommand("nav.review") }
        DK.MenuSeparator { }
        DK.MenuItem { text: qsTr("灵感收件箱"); onTriggered: root.activateCommand("nav.ideas") }
    }
    DK.Menu {
        id: viewMenu
        objectName: "titleViewPopup"
        parent: root
        x: viewButton.x + leftActions.x
        y: root.height
        width: 190
        DK.MenuItem {
            text: qsTr("侧边栏")
            checkable: true
            checked: AppController.railVisible
            onTriggered: root.activateCommand("layout.sidebar")
        }
        DK.MenuItem {
            text: qsTr("AI 协作台")
            checkable: true
            checked: AppController.aiVisible
            onTriggered: root.activateCommand("layout.ai")
        }
        DK.MenuSeparator { }
        DK.MenuItem {
            objectName: "openAppearanceSettings"
            text: qsTr("外观设置")
            onTriggered: root.appearanceRequested()
        }
    }

    CommandPalette {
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

