pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls as QQC
import QtQuick.Window
import MoyuApp
import DesignKit as DK

Rectangle {
    id: root
    required property var catalog
    objectName: "windowTitleBar"
    signal applicationSettingsRequested()
    signal applicationSettingsBackRequested()
    signal welcomeRequested()
    signal projectSelected(string id)
    signal newProjectRequested()
    signal inboxRequested()
    signal workspaceRequested()
    property bool welcomeVisible: false
    property bool inboxVisible: false
    property bool applicationSettingsVisible: false
    color: AppTheme.surfaceContainerLowest

    component MenuButton: DK.Button {
        id: menuButton
        property bool menuVisible: false

        width: 50
        hoverEnabled: true
        contentItem: Text {
            text: menuButton.text
            color: AppTheme.textSecondary
            font.pixelSize: AppTheme.fontSizeBodySmall
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
        }
        background: Rectangle {
            radius: AppTheme.radiusNone
            color: menuButton.hovered || menuButton.menuVisible ? AppTheme.surfaceContainerHighest : AppTheme.transparent
        }
    }

    component TitleActionButton: DK.IconButton {
        id: actionButton
        implicitWidth: root.height
        implicitHeight: root.height
        iconSize: AppTheme.iconSizeSm
        background: Rectangle {
            radius: AppTheme.radiusNone
            color: actionButton.down || actionButton.hovered ? AppTheme.surfaceContainerHighest
                 : actionButton.selected ? AppTheme.accentContainer : AppTheme.transparent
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
        UiCommands.executeCommand(id);
        commandPopup.close();
    }

    // Rectangle {
    //     anchors.left: parent.left
    //     anchors.right: parent.right
    //     anchors.bottom: parent.bottom
    //     height: AppTheme.dividerWidth
    //     color: AppTheme.outlineVariant
    // }

    Row {
        id: leftActions
        visible: !root.applicationSettingsVisible
        anchors.left: parent.left
        anchors.leftMargin: AppTheme.spacingSm
        anchors.verticalCenter: parent.verticalCenter
        height: parent.height
        spacing: AppTheme.spacingXs

        Item {
            width: 34
            height: parent.height
            Text {
                anchors.centerIn: parent
                text: qsTr("墨")
                color: AppTheme.accent
                font.pixelSize: AppTheme.fontSizeTitle2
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
        anchors.left: parent.left
        anchors.leftMargin: AppTheme.spacingMd
        anchors.verticalCenter: parent.verticalCenter
        height: parent.height
        spacing: AppTheme.spacingSm
        visible: root.applicationSettingsVisible

        TitleActionButton {
            objectName: "applicationSettingsBackButton"
            iconName: "chevronLeftMed"
            hint: qsTr("返回")
            onClicked: root.applicationSettingsBackRequested()
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: qsTr("应用设置")
            color: AppTheme.textPrimary
            font.pixelSize: AppTheme.fontSizeBodyLarge
            font.bold: true
        }
    }

    Row {
        id: commandArea
        visible: !root.applicationSettingsVisible
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.verticalCenter: parent.verticalCenter
        width: Math.min(620, root.width - leftActions.width - rightActions.width - 48)
        height: 30
        spacing: AppTheme.spacingXs

        TitleActionButton {
            id: backButton
            objectName: "titleBackButton"
            width: 30
            height: parent.height
            iconSize: AppTheme.iconSizeSm
            iconName: "chevronLeftMed"
            hint: qsTr("返回")
            enabled: !root.welcomeVisible && !root.inboxVisible && UiCommands.canGoBack
            onClicked: UiCommands.goBack()
            background: Rectangle {
                radius: AppTheme.radiusSm
                color: backButton.down || backButton.hovered ? AppTheme.surfaceContainerHighest
                                 : backButton.selected ? AppTheme.accentContainer : AppTheme.transparent
            }
        }

        Rectangle {
            id: commandBox
            width: commandArea.width - backButton.width - commandArea.spacing
            height: parent.height
            radius: AppTheme.radiusSm
            color: commandField.activeFocus ? AppTheme.surfaceContainerHighest : AppTheme.surfaceContainerHigh
            border.color: commandField.activeFocus ? AppTheme.accent : AppTheme.outline

            Text {
                anchors.left: parent.left
                anchors.leftMargin: AppTheme.spacingSm
                anchors.verticalCenter: parent.verticalCenter
                text: qsTr("⌕")
                color: AppTheme.textSecondary
                font.pixelSize: AppTheme.fontSizeTitle2
            }
            QQC.TextField {
                id: commandField
                objectName: "titleCommandField"
                anchors.fill: parent
                leftPadding: AppTheme.spacingXl + AppTheme.spacingMd
                rightPadding: AppTheme.spacingXl + AppTheme.spacingXl
                topPadding: AppTheme.spacingNone
                bottomPadding: AppTheme.spacingNone
                color: AppTheme.textPrimary
                placeholderTextColor: AppTheme.textSecondary
                placeholderText: root.inboxVisible ? qsTr("灵感收件箱  ·  搜索命令")
                                 : root.welcomeVisible ? qsTr("欢迎页  ·  搜索命令")
                                 : UiState.module === "ideas" ? "全局收件箱  ·  灵感"
                                 : root.catalog.projectTitle + "  ·  " + UiState.moduleTitle
                font.pixelSize: AppTheme.fontSizeBody
                selectByMouse: true
                background: Item {}
                onActiveFocusChanged: if (activeFocus) commandPopup.open()
                onTextEdited: {
                    UiCommands.setQuery(text);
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
                anchors.rightMargin: AppTheme.spacingSm
                anchors.verticalCenter: parent.verticalCenter
                text: qsTr("Ctrl+K")
                color: AppTheme.textTertiary
                font.pixelSize: AppTheme.fontSizeCaption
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
        spacing: AppTheme.spacingXs

        TitleActionButton {
            objectName: "toggleAi"
            iconName: "chatSparkle"
            hint: UiState.aiVisible ? qsTr("收起 AI 协作台") : qsTr("打开 AI 协作台")
            selected: UiState.aiVisible
            visible: !root.welcomeVisible && !root.inboxVisible && !root.applicationSettingsVisible
            onClicked: UiCommands.executeCommand("layout.ai")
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
                radius: AppTheme.radiusNone
                color: closeButton.down || closeButton.hovered ? AppTheme.errorColor : AppTheme.transparent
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
            model: root.catalog.projects()
            delegate: DK.MenuItem {
                required property string itemId
                required property string title
                objectName: "titleSwitchProject-" + itemId
                text: title
                checkable: true
                checked: itemId === UiState.currentProjectId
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
            checked: UiState.railVisible
            onTriggered: root.activateCommand("layout.sidebar")
        }
        DK.MenuItem {
            text: qsTr("AI 协作台")
            checkable: true
            checked: UiState.aiVisible
            onTriggered: root.activateCommand("layout.ai")
        }
        DK.MenuSeparator { }
        DK.MenuItem {
            objectName: "openApplicationSettings"
            text: qsTr("应用设置")
            onTriggered: root.applicationSettingsRequested()
        }
    }

    CommandPalette {
        id: commandPopup
        objectName: "titleCommandPopup"
        parent: root
        x: commandArea.x + backButton.width + commandArea.spacing
        y: root.height + AppTheme.spacingXs
        width: commandBox.width
        height: Math.min(360, Math.max(52, count * 44 + 12))
        model: UiCommands.results
        onActivated: entry => root.activateCommand(entry.id)
        onClosed: {
            commandField.text = "";
            UiCommands.setQuery("");
        }
    }

    Connections {
        target: UiCommands
        function onResultsChanged(): void { commandPopup.currentIndex = 0; }
    }
    Shortcut {
        sequences: ["Ctrl+K", "Ctrl+P"]
        context: Qt.ApplicationShortcut
        enabled: !root.applicationSettingsVisible
        onActivated: {
            commandField.forceActiveFocus();
            commandPopup.open();
        }
    }
}

