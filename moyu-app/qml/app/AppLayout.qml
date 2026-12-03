import QtQuick
import QtQuick.Layouts
import MoyuApp
import DesignKit as DK
Item {
    id: root
    objectName: "appLayout"
    signal appearanceRequested()
    property bool startupWelcome: true
    property bool settingsPrewarmEnabled: true
    property bool welcomeVisible: startupWelcome
    readonly property bool inboxVisible: welcomeVisible && welcomePage.viewIndex === 1
    readonly property bool inProject: !welcomeVisible
    property bool workspacePagesReady: false
    property bool workspacePagesSuspended: true
    property string pendingProjectId: ""
    onInProjectChanged: {
        if (!workspacePagesReady) return
        if (inProject) activateWorkspacePages()
        else {
            settingsPrewarmTimer.stop()
            pagePrewarmTimer.stop()
        }
    }
    property bool awaitingNewProject: false
    property string projectBeforeCreation: ""
    property real sidebarWidth: AppController.railVisible
                                ? (width < 1320 ? 190 : 218) : 64
    property real preferredDockWidth: width < 1320 ? 290 : 320
    readonly property real maxDockWidth: Math.max(260, Math.min(700, width - sidebarWidth - 500))
    property bool resizingAi: false
    property real dockWidth: AppController.aiVisible
                             ? Math.min(Math.max(260, preferredDockWidth), maxDockWidth) : 0
    property int shownPage: AppController.ProjectModule
    readonly property string shownModule: moduleName(shownPage)
    property string pendingCharacterProgressionId: ""
    property int requestedPage: -1
    property int stagedPage: -1
    property int stagedFrames: 0
    property string settingsCacheProjectId: ""
    property bool settingsCacheResetPending: false
    onShownPageChanged: if (shownPage === AppController.ProjectModule) scheduleSettingsPrewarm()
    Behavior on sidebarWidth { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
    Behavior on dockWidth {
        enabled: !root.resizingAi
        NumberAnimation { duration: 220; easing.type: Easing.OutCubic }
    }

    function moduleName(page: int): string {
        switch (page) {
        case AppController.SettingModule: return "setting";
        case AppController.OutlineModule: return "outline";
        case AppController.ChapterModule: return "chapter";
        case AppController.ReviewModule: return "review";
        case AppController.IdeasModule: return "ideas";
        default: return "project";
        }
    }

    function openProject(id: string): void {
        awaitingNewProject = false;
        pendingProjectId = "";
        pendingProjectOpenTimer.stop();
        const switchingProject = id !== AppController.currentProjectId;
        const wasInProject = inProject;
        if (switchingProject && workspacePageLoading()) {
            pendingProjectId = id;
            pendingProjectOpenTimer.start();
            return;
        }
        if (switchingProject) {
            suspendWorkspacePages();
            AppController.selectProject(id);
        }
        AppController.module = "project";
        welcomeVisible = false;
        if (wasInProject && switchingProject)
            activateWorkspacePages();
    }

    function showWelcome(): void {
        pendingProjectId = "";
        pendingProjectOpenTimer.stop();
        welcomePage.viewIndex = 0;
        welcomeVisible = true;
    }

    function showInbox(): void {
        if (inProject) {
            AppController.module = "ideas";
            return;
        }
        welcomePage.viewIndex = 1;
        welcomeVisible = true;
    }

    function startNewProject(): void {
        projectBeforeCreation = AppController.currentProjectId;
        awaitingNewProject = true;
        AppController.requestForm("project", "");
    }

    function hostFor(page: int): Rectangle {
        switch (page) {
        case AppController.SettingModule: return settingsHost;
        case AppController.OutlineModule: return outlineHost;
        case AppController.ChapterModule: return chapterHost;
        case AppController.ReviewModule: return reviewHost;
        case AppController.IdeasModule: return ideasHost;
        default: return projectHost;
        }
    }

    function loaderFor(page: int): Loader {
        switch (page) {
        case AppController.SettingModule: return settingsLoader;
        case AppController.OutlineModule: return outlineLoader;
        case AppController.ChapterModule: return chapterLoader;
        case AppController.ReviewModule: return reviewLoader;
        case AppController.IdeasModule: return ideasLoader;
        default: return projectLoader;
        }
    }

    function workspacePageLoading(): bool {
        for (const loader of [projectLoader, settingsLoader, outlineLoader,
                              chapterLoader, reviewLoader, ideasLoader]) {
            if (loader.status === Loader.Loading)
                return true;
        }
        if (projectLoader.item && projectLoader.item.dashboardLoading)
            return true;
        return false;
    }

    function suspendWorkspacePages(): void {
        workspacePagesSuspended = true;
        settingsPrewarmTimer.stop();
        pagePrewarmTimer.stop();
        pageReveal.stop();
        requestedPage = -1;
        stagedPage = -1;
        stagedFrames = 0;
        pendingCharacterProgressionId = "";
        for (const loader of [projectLoader, settingsLoader, outlineLoader,
                              chapterLoader, reviewLoader, ideasLoader])
            loader.active = false;
        for (const host of [settingsHost, outlineHost, chapterHost, reviewHost, ideasHost]) {
            host.visible = false;
            host.z = 0;
        }
        projectHost.visible = true;
        projectHost.z = 1;
        shownPage = AppController.ProjectModule;
    }

    function activateWorkspacePages(): void {
        workspacePagesSuspended = false;
        projectLoader.active = true;
        requestPage(AppController.currentModule);
        scheduleSettingsPrewarm();
        pagePrewarmTimer.restart();
    }

    function scheduleSettingsPrewarm(): void {
        if (settingsPrewarmEnabled && inProject && !workspacePagesSuspended
                && !settingsLoader.active && projectLoader.status === Loader.Ready
                && shownPage === AppController.ProjectModule
                && requestedPage < 0 && stagedPage < 0)
            settingsPrewarmTimer.restart()
    }

    function resetSettingsCacheIfHidden(): void {
        if (!settingsCacheResetPending || settingsHost.visible
                || requestedPage === AppController.SettingModule
                || stagedPage === AppController.SettingModule)
            return
        settingsLoader.active = false
        settingsCacheResetPending = false
        scheduleSettingsPrewarm()
    }

    function showCharacterProgression(id: string): void {
        AppController.selectedCharacterId = id;
        pendingCharacterProgressionId = id;
        AppController.module = "setting";
        settingsLoader.active = true;
        if (settingsLoader.item) {
            settingsLoader.item.showCharacterProgression(id);
            pendingCharacterProgressionId = "";
        }
    }

    function requestPage(page: int): void {
        if (workspacePagesSuspended) return;
        if (page === shownPage) {
            requestedPage = -1;
            if (stagedPage >= 0)
                hostFor(stagedPage).visible = false;
            stagedPage = -1;
            pageReveal.stop();
            return;
        }
        if (stagedPage >= 0 && stagedPage !== page) {
            hostFor(stagedPage).visible = false;
            stagedPage = -1;
            pageReveal.stop();
        }
        requestedPage = page;
        const incoming = loaderFor(page);
        incoming.active = true;
        if (incoming.status === Loader.Ready)
            pageReady(page);
        else if (incoming.status === Loader.Error)
            pageFailed(page);
    }

    function pageReady(page: int): void {
        if (page !== requestedPage || page === shownPage
                || stagedPage === page)
            return;
        // Render the new page behind the current opaque page before revealing it.
        const incoming = hostFor(page);
        incoming.z = 0;
        incoming.visible = true;
        hostFor(shownPage).z = 1;
        stagedPage = page;
        stagedFrames = 0;
        pageReveal.start();
    }

    function completePage(): void {
        if (stagedPage < 0 || stagedPage !== requestedPage
                || loaderFor(stagedPage).status !== Loader.Ready)
            return;
        const outgoing = hostFor(shownPage);
        const incoming = hostFor(stagedPage);
        outgoing.visible = false;
        outgoing.z = 0;
        incoming.z = 1;
        incoming.forceActiveFocus();
        shownPage = stagedPage;
        requestedPage = -1;
        stagedPage = -1;
        resetSettingsCacheIfHidden();
    }

    function pageFailed(page: int): void {
        if (page !== requestedPage)
            return;
        requestedPage = -1;
        if (stagedPage === page) {
            hostFor(page).visible = false;
            stagedPage = -1;
            pageReveal.stop();
        }
        WorkspaceCommands.revertFailedNavigation(shownPage);
        AppController.notifyUser(qsTr("页面打开失败，已保留当前页面"));
        resetSettingsCacheIfHidden();
    }

    Component.onCompleted: {
        root.settingsCacheProjectId = AppController.currentProjectId
        root.workspacePagesReady = true
        if (root.inProject) root.activateWorkspacePages()
    }
    FrameAnimation {
        id: pageReveal
        onTriggered: {
            if (root.stagedPage < 0) {
                stop();
                return;
            }
            if (++root.stagedFrames >= 2) {
                stop();
                root.completePage();
            }
        }
    }
    Timer {
        id: pendingProjectOpenTimer
        interval: 16
        repeat: true
        onTriggered: {
            if (root.workspacePageLoading()) return;
            stop();
            const id = root.pendingProjectId;
            root.pendingProjectId = "";
            if (id) root.openProject(id);
        }
    }
    Timer {
        id: settingsPrewarmTimer
        interval: 400
        repeat: false
        onTriggered: {
            if (root.settingsPrewarmEnabled && root.inProject
                    && !root.workspacePagesSuspended && !settingsLoader.active
                    && root.shownPage === AppController.ProjectModule
                    && root.requestedPage < 0 && root.stagedPage < 0
                    && projectLoader.status === Loader.Ready)
                settingsLoader.active = true
        }
    }
    Timer {
        id: pagePrewarmTimer
        // Incubate one page at a time while navigation is idle.
        interval: 180
        repeat: true
        running: false
        onTriggered: {
            if (!root.inProject || root.workspacePagesSuspended
                    || projectLoader.status !== Loader.Ready || root.requestedPage >= 0)
                return;
            if (root.settingsPrewarmEnabled && root.inProject
                    && root.shownPage === AppController.ProjectModule) {
                if (!settingsLoader.active || settingsLoader.status === Loader.Loading)
                    return;
                if (settingsLoader.item && !settingsLoader.item.prewarmComplete
                        && !settingsLoader.item.prewarmFailed)
                    return;
            }
            if (!outlineLoader.active) {
                outlineLoader.active = true;
                return;
            }
            if (outlineLoader.status !== Loader.Ready
                    && outlineLoader.status !== Loader.Error)
                return;
            if (!chapterLoader.active) {
                chapterLoader.active = true;
                return;
            }
            if (chapterLoader.status !== Loader.Ready
                    && chapterLoader.status !== Loader.Error)
                return;
            if (!reviewLoader.active) {
                reviewLoader.active = true;
                return;
            }
            if (reviewLoader.status === Loader.Ready
                    || reviewLoader.status === Loader.Error)
                stop();
        }
    }
    Connections {
        target: AppController
        function onModuleChanged(): void {
            if (root.inProject)
                root.requestPage(AppController.currentModule);
        }
        function onProjectChanged(): void {
            const projectId = AppController.currentProjectId
            if (projectId !== root.settingsCacheProjectId) {
                root.settingsCacheProjectId = projectId
                root.settingsCacheResetPending = true
                root.pendingCharacterProgressionId = ""
                settingsPrewarmTimer.stop()
                Qt.callLater(root.resetSettingsCacheIfHidden)
            }
            if (root.awaitingNewProject
                    && AppController.currentProjectId !== root.projectBeforeCreation)
                root.openProject(AppController.currentProjectId);
        }
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 0
        TitleBar {
            Layout.fillWidth: true
            Layout.preferredHeight: 42
            welcomeVisible: root.welcomeVisible
            inboxVisible: root.inboxVisible
            onAppearanceRequested: root.appearanceRequested()
            onWelcomeRequested: root.showWelcome()
            onProjectSelected: id => root.openProject(id)
            onNewProjectRequested: root.startNewProject()
            onInboxRequested: root.showInbox()
            onWorkspaceRequested: root.welcomeVisible = false
        }

        WelcomePage {
            id: welcomePage
            visible: root.welcomeVisible
            Layout.fillWidth: true
            Layout.fillHeight: true
            onProjectOpened: id => root.openProject(id)
            onCreateRequested: root.startNewProject()
        }

        RowLayout {
            visible: root.inProject
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 0
            LeftSideBar {
                activeIndex: AppController.moduleIndex
                compact: !AppController.railVisible
                Layout.preferredWidth: root.sidebarWidth
                Layout.minimumWidth: 64
                Layout.maximumWidth: 218
                Layout.fillHeight: true
                onModuleSelected: module => AppController.module = module
                border.width:0
            }
            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                Rectangle {
                    id: projectHost
                    anchors.fill: parent
                    color: AppTheme.background
                    z: 1
                    visible: true
                    Loader {
                        id: projectLoader
                        objectName: "projectLoader"
                        anchors.fill: parent
                        asynchronous: true
                        active: false
                        sourceComponent: projectComponent
                        onLoaded: {
                            root.pageReady(AppController.ProjectModule)
                            root.scheduleSettingsPrewarm()
                        }
                        onStatusChanged: if (status === Loader.Error) root.pageFailed(AppController.ProjectModule)
                    }
                }
                Rectangle {
                    id: settingsHost
                    anchors.fill: parent
                    color: AppTheme.background
                    visible: false
                    Loader {
                        id: settingsLoader
                        objectName: "settingsLoader"
                        anchors.fill: parent
                        asynchronous: true
                        active: false
                        sourceComponent: settingsComponent
                        onLoaded: {
                            if (root.pendingCharacterProgressionId !== "") {
                                item.showCharacterProgression(root.pendingCharacterProgressionId);
                                root.pendingCharacterProgressionId = "";
                            }
                            root.pageReady(AppController.SettingModule);
                        }
                        onStatusChanged: if (status === Loader.Error) root.pageFailed(AppController.SettingModule)
                    }
                }
                Rectangle {
                    id: outlineHost
                    anchors.fill: parent
                    color: AppTheme.background
                    visible: false
                    Loader {
                        id: outlineLoader
                        objectName: "outlineLoader"
                        anchors.fill: parent
                        asynchronous: true
                        active: false
                        sourceComponent: outlineComponent
                        onLoaded: root.pageReady(AppController.OutlineModule)
                        onStatusChanged: if (status === Loader.Error) root.pageFailed(AppController.OutlineModule)
                    }
                }
                Rectangle {
                    id: chapterHost
                    anchors.fill: parent
                    color: AppTheme.background
                    visible: false
                    Loader {
                        id: chapterLoader
                        objectName: "chapterLoader"
                        anchors.fill: parent
                        asynchronous: true
                        active: false
                        sourceComponent: chapterComponent
                        onLoaded: root.pageReady(AppController.ChapterModule)
                        onStatusChanged: if (status === Loader.Error) root.pageFailed(AppController.ChapterModule)
                    }
                }
                Rectangle {
                    id: reviewHost
                    anchors.fill: parent
                    color: AppTheme.background
                    visible: false
                    Loader {
                        id: reviewLoader
                        objectName: "reviewLoader"
                        anchors.fill: parent
                        asynchronous: true
                        active: false
                        sourceComponent: reviewComponent
                        onLoaded: root.pageReady(AppController.ReviewModule)
                        onStatusChanged: if (status === Loader.Error) root.pageFailed(AppController.ReviewModule)
                    }
                }
                Rectangle {
                    id: ideasHost
                    anchors.fill: parent
                    color: AppTheme.background
                    visible: false
                    Loader {
                        id: ideasLoader
                        objectName: "ideasLoader"
                        anchors.fill: parent
                        asynchronous: true
                        active: false
                        sourceComponent: ideasComponent
                        onLoaded: root.pageReady(AppController.IdeasModule)
                        onStatusChanged: if (status === Loader.Error) root.pageFailed(AppController.IdeasModule)
                    }
                }
                Text {
                    anchors.centerIn: parent
                    visible: projectLoader.status !== Loader.Ready
                    text: qsTr("正在打开…")
                    color: AppTheme.dim
                    font.pixelSize: 12
                }
            }
            Item {
                Layout.preferredWidth: root.dockWidth
                Layout.minimumWidth: 0
                Layout.maximumWidth: 700
                Layout.fillHeight: true
                visible: root.dockWidth > 0

                Loader {
                    anchors.fill: parent
                    asynchronous: true
                    active: AppController.aiVisible
                    sourceComponent: aiDockComponent
                }
                Item {
                    id: resizeHandle
                    objectName: "aiDockResizeHandle"
                    anchors.left: parent.left
                    anchors.top: parent.top
                    anchors.bottom: parent.bottom
                    width: 10
                    z: 2

                    Rectangle {
                        anchors.left: parent.left
                        anchors.leftMargin: 3
                        anchors.verticalCenter: parent.verticalCenter
                        width: 3
                        height: 48
                        radius: 1
                        color: resizeArea.containsMouse || resizeArea.pressed
                               ? AppTheme.blue : AppTheme.borderStrong
                    }
                    MouseArea {
                        id: resizeArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.SizeHorCursor
                        property real startX: 0
                        property real startWidth: 0
                        onPressed: mouse => {
                            startX = mapToItem(root, mouse.x, mouse.y).x;
                            startWidth = root.dockWidth;
                            root.resizingAi = true;
                        }
                        onPositionChanged: mouse => {
                            if (!pressed)
                                return;
                            const currentX = mapToItem(root, mouse.x, mouse.y).x;
                            root.preferredDockWidth = Math.max(260,
                                Math.min(root.maxDockWidth, startWidth + startX - currentX));
                        }
                        onReleased: root.resizingAi = false
                        onCanceled: root.resizingAi = false
                        onDoubleClicked: root.preferredDockWidth = root.width < 1320 ? 290 : 320
                    }
                    DK.ToolTip {
                        parent: resizeHandle
                        visible: resizeArea.containsMouse && !resizeArea.pressed
                        text: qsTr("拖动调整 AI 工作台宽度；双击重置")
                    }
                }
            }
        }
        StatusBar {
            visible: root.inProject
            Layout.fillWidth: true
            Layout.preferredHeight: 30
        }
    }

    Component { id: projectComponent; ProjectPage {
        onPersonProgressionRequested: id => root.showCharacterProgression(id)
    } }
    Component { id: settingsComponent; SettingsPage {
        workspaceActive: root.inProject
        prewarmEnabled: root.settingsPrewarmEnabled && root.inProject
    } }
    Component { id: outlineComponent; OutlinePage {  } }
    Component { id: chapterComponent; ChapterPage {  } }
    Component { id: reviewComponent; ReviewPage {  } }
    Component { id: ideasComponent; IdeasPage {  } }
    Component { id: aiDockComponent; AiDock {  } }
}
