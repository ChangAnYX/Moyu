import QtQuick
import QtQuick.Layouts
import MoyuApp
import DesignKit as DK

Item {
    id: root
    objectName: "appLayout"
    required property var catalog
    property bool applicationSettingsVisible: false
    function openApplicationSettings(): void { applicationSettingsVisible = true }
    function closeApplicationSettings(): void {
        const result = ParamController.flush()
        if (result.code === 200) applicationSettingsVisible = false
    }
    property bool startupWelcome: true
    property bool settingsPrewarmEnabled: true
    property bool welcomeVisible: startupWelcome
    readonly property bool inboxVisible: welcomeVisible && welcomePage.viewIndex === 1
    readonly property bool inProject: !welcomeVisible
    property bool workspacePagesReady: false
    property bool workspacePagesSuspended: true
    property bool projectMutationInProgress: false
    property string projectMutationModule: "project"
    property string pendingProjectId: ""
    onInProjectChanged: {
        if (!workspacePagesReady) return
        if (inProject) activateWorkspacePages()
        else {
            settingsPrewarmTimer.stop()
            pagePrewarmTimer.stop()
        }
    }
    property real sidebarWidth: UiState.railVisible
                                ? (width < 1320 ? 190 : 218) : 64
    readonly property real workspaceMinimumWidth: 800
    readonly property real aiDockMinimumWidth: 350
    readonly property real aiDockMaximumWidth: Math.max(aiDockMinimumWidth,
        width - sidebarWidth - workspaceMinimumWidth)
    readonly property real aiDockDefaultWidth: width < 1320
                                               ? aiDockMinimumWidth : 350
    property real preferredDockWidth: aiDockDefaultWidth
    property bool resizingAi: false
    property real dockWidth: UiState.aiVisible
                             ? constrainAiDockWidth(preferredDockWidth)
                             : AppTheme.spacingNone
    property int shownPage: UiState.projectModule
    readonly property string shownModule: moduleName(shownPage)
    property string pendingCharacterProgressionId: ""
    property var pendingEventSource: null
    property int requestedPage: -1
    property int stagedPage: -1
    property int stagedFrames: 0
    property string settingsCacheProjectId: ""
    property bool settingsCacheResetPending: false
    onShownPageChanged: if (shownPage === UiState.projectModule) scheduleSettingsPrewarm()
    Behavior on sidebarWidth { NumberAnimation { duration: AppTheme.motionSlow; easing.type: Easing.OutCubic } }
    Behavior on dockWidth {
        enabled: !root.resizingAi
        NumberAnimation { duration: AppTheme.motionSlow; easing.type: Easing.OutCubic }
    }

    function constrainAiDockWidth(value: real): real {
        return Math.min(Math.max(aiDockMinimumWidth, value), aiDockMaximumWidth)
    }

    function moduleName(page: int): string {
        switch (page) {
        case UiState.settingModule: return "setting";
        case UiState.outlineModule: return "outline";
        case UiState.chapterModule: return "chapter";
        case UiState.reviewModule: return "review";
        case UiState.ideasModule: return "ideas";
        default: return "project";
        }
    }

    function openProject(id: string): void {
        pendingProjectId = "";
        pendingProjectOpenTimer.stop();
        const switchingProject = id !== UiState.currentProjectId;
        const wasInProject = inProject;
        if (switchingProject && workspacePageLoading()) {
            pendingProjectId = id;
            pendingProjectOpenTimer.start();
            return;
        }
        if (switchingProject) {
            if (!flushPendingEdits()) return;
            try {
                ProjectAPI.markOpened(id)
            } catch (error) {
                UiState.notifyUser(qsTr("无法打开项目"))
                return
            }
            suspendWorkspacePages();
            UiState.currentProjectId = id
        }
        UiState.module = "project";
        if (switchingProject || !wasInProject)
            UiCommands.resetNavigation();
        welcomeVisible = false;
        if (wasInProject && switchingProject)
            activateWorkspacePages();
    }

    function flushPendingEdits(): bool {
        if (settingsLoader.item && settingsLoader.item.flushPendingStoryEdits
                && !settingsLoader.item.flushPendingStoryEdits()) return false
        return !chapterLoader.item || !chapterLoader.item.flushPendingEdits
               || chapterLoader.item.flushPendingEdits()
    }

    function beginCurrentProjectMutation(): bool {
        if (!flushPendingEdits()) return false
        pendingProjectId = ""
        pendingProjectOpenTimer.stop()
        projectMutationModule = UiState.module
        projectMutationInProgress = true
        suspendWorkspacePages()
        return true
    }

    function finishCurrentProjectMutation(success: bool): void {
        if (!projectMutationInProgress) return
        projectMutationInProgress = false
        UiState.module = success ? "project" : projectMutationModule
        if (inProject) activateWorkspacePages()
    }

    function showWelcome(): void {
        pendingProjectId = "";
        pendingProjectOpenTimer.stop();
        welcomePage.viewIndex = 0;
        welcomeVisible = true;
    }

    function showInbox(): void {
        if (inProject) {
            UiState.module = "ideas";
            return;
        }
        welcomePage.viewIndex = 1;
        welcomeVisible = true;
    }

    function startNewProject(): void {
        UiState.requestForm("project", "");
    }

    function hostFor(page: int): Rectangle {
        switch (page) {
        case UiState.settingModule: return settingsHost;
        case UiState.outlineModule: return outlineHost;
        case UiState.chapterModule: return chapterHost;
        case UiState.reviewModule: return reviewHost;
        case UiState.ideasModule: return ideasHost;
        default: return projectHost;
        }
    }

    function loaderFor(page: int): Loader {
        switch (page) {
        case UiState.settingModule: return settingsLoader;
        case UiState.outlineModule: return outlineLoader;
        case UiState.chapterModule: return chapterLoader;
        case UiState.reviewModule: return reviewLoader;
        case UiState.ideasModule: return ideasLoader;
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
        }
        projectHost.visible = true;
        shownPage = UiState.projectModule;
    }

    function activateWorkspacePages(): void {
        workspacePagesSuspended = false;
        projectLoader.active = true;
        requestPage(UiState.currentModule);
        scheduleSettingsPrewarm();
        pagePrewarmTimer.restart();
    }

    function scheduleSettingsPrewarm(): void {
        if (settingsPrewarmEnabled && inProject && !workspacePagesSuspended
                && !settingsLoader.active && projectLoader.status === Loader.Ready
                && shownPage === UiState.projectModule
                && requestedPage < 0 && stagedPage < 0)
            settingsPrewarmTimer.restart()
    }

    function resetSettingsCacheIfHidden(): void {
        if (!settingsCacheResetPending || settingsHost.visible
                || requestedPage === UiState.settingModule
                || stagedPage === UiState.settingModule)
            return
        if (settingsLoader.item && settingsLoader.item.flushPendingStoryEdits
                && !settingsLoader.item.flushPendingStoryEdits()) return
        settingsLoader.active = false
        settingsCacheResetPending = false
        scheduleSettingsPrewarm()
    }

    function showCharacterProgression(id: string): void {
        UiState.selectedCharacterId = id;
        pendingCharacterProgressionId = id;
        UiState.module = "setting";
        settingsLoader.active = true;
        if (settingsLoader.item) {
            settingsLoader.item.showCharacterProgression(id);
            pendingCharacterProgressionId = "";
        }
    }

    function revealPendingEventSource(): void {
        if (!pendingEventSource || outlineLoader.status !== Loader.Ready
                || !outlineLoader.item) return
        if (outlineLoader.item.revealEvent(pendingEventSource.chapterId,
                                           pendingEventSource.eventId))
            pendingEventSource = null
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
        incoming.visible = true;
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
        UiCommands.revertFailedNavigation(shownPage);
        UiState.notifyUser(qsTr("页面打开失败，已保留当前页面"));
        resetSettingsCacheIfHidden();
    }

    Component.onCompleted: {
        root.settingsCacheProjectId = UiState.currentProjectId
        UiCommands.attach(UiState)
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
                    && root.shownPage === UiState.projectModule
                    && root.requestedPage < 0 && root.stagedPage < 0
                    && projectLoader.status === Loader.Ready)
                settingsLoader.active = true
        }
    }
    Timer {
        id: pagePrewarmTimer
        interval: AppTheme.motionNormal
        repeat: true
        running: false
        onTriggered: {
            if (!root.inProject || root.workspacePagesSuspended
                    || projectLoader.status !== Loader.Ready || root.requestedPage >= 0)
                return;
            if (root.settingsPrewarmEnabled && root.inProject
                    && root.shownPage === UiState.projectModule) {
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
        target: UiState
        function onModuleChanged(): void {
            if (root.inProject) {
                UiCommands.recordNavigation(UiState.module)
                root.requestPage(UiState.currentModule);
            }
        }
        function onSourceRequested(chapterId: string, eventId: string): void {
            root.pendingEventSource = { chapterId: chapterId, eventId: eventId }
            root.revealPendingEventSource()
        }
        function onCurrentProjectIdChanged(): void {
            const projectId = UiState.currentProjectId
            if (projectId !== root.settingsCacheProjectId) {
                root.settingsCacheProjectId = projectId
                UiCommands.resetNavigation()
                root.settingsCacheResetPending = true
                root.pendingCharacterProgressionId = ""
                settingsPrewarmTimer.stop()
                Qt.callLater(root.resetSettingsCacheIfHidden)
            }
        }
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: AppTheme.spacingNone

        TitleBar {
            catalog: root.catalog
            Layout.fillWidth: true
            Layout.preferredHeight: 38
            welcomeVisible: root.welcomeVisible
            inboxVisible: root.inboxVisible
            applicationSettingsVisible: root.applicationSettingsVisible
            onApplicationSettingsRequested: root.openApplicationSettings()
            onApplicationSettingsBackRequested: root.closeApplicationSettings()
            onWelcomeRequested: root.showWelcome()
            onProjectSelected: id => root.openProject(id)
            onNewProjectRequested: root.startNewProject()
            onInboxRequested: root.showInbox()
            onWorkspaceRequested: root.welcomeVisible = false
        }

        WelcomePage {
            id: welcomePage
            catalog: root.catalog
            visible: root.welcomeVisible && !root.applicationSettingsVisible
            Layout.fillWidth: true
            Layout.fillHeight: true
            onProjectOpened: id => root.openProject(id)
            onCreateRequested: root.startNewProject()
        }

        RowLayout {
            visible: root.inProject && !root.applicationSettingsVisible
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: AppTheme.spacingNone

            LeftSideBar {
                catalog: root.catalog
                activeIndex: UiState.moduleIndex
                compact: !UiState.railVisible
                Layout.preferredWidth: root.sidebarWidth
                Layout.minimumWidth: 64
                Layout.maximumWidth: 218
                Layout.fillHeight: true
                onModuleSelected: module => UiState.module = module
                border.width:AppTheme.spacingNone
            }

            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.minimumWidth: root.workspaceMinimumWidth
                clip: true
                Rectangle {
                    id: projectHost
                    anchors.fill: parent
                    color: AppTheme.surface
                    visible: true
                    Loader {
                        id: projectLoader
                        objectName: "projectLoader"
                        anchors.fill: parent
                        asynchronous: true
                        active: false
                        sourceComponent: projectComponent
                        onLoaded: {
                            root.pageReady(UiState.projectModule)
                            root.scheduleSettingsPrewarm()
                        }
                        onStatusChanged: if (status === Loader.Error) root.pageFailed(UiState.projectModule)
                    }
                }
                Rectangle {
                    id: settingsHost
                    anchors.fill: parent
                    color: AppTheme.surface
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
                            root.pageReady(UiState.settingModule);
                        }
                        onStatusChanged: if (status === Loader.Error) root.pageFailed(UiState.settingModule)
                    }
                }
                Rectangle {
                    id: outlineHost
                    anchors.fill: parent
                    color: AppTheme.surface
                    visible: false
                    Loader {
                        id: outlineLoader
                        objectName: "outlineLoader"
                        anchors.fill: parent
                        asynchronous: true
                        active: false
                        sourceComponent: outlineComponent
                        onLoaded: {
                            root.revealPendingEventSource()
                            root.pageReady(UiState.outlineModule)
                        }
                        onStatusChanged: if (status === Loader.Error) root.pageFailed(UiState.outlineModule)
                    }
                }
                Rectangle {
                    id: chapterHost
                    anchors.fill: parent
                    color: AppTheme.surface
                    visible: false
                    Loader {
                        id: chapterLoader
                        objectName: "chapterLoader"
                        anchors.fill: parent
                        asynchronous: true
                        active: false
                        sourceComponent: chapterComponent
                        onLoaded: root.pageReady(UiState.chapterModule)
                        onStatusChanged: if (status === Loader.Error) root.pageFailed(UiState.chapterModule)
                    }
                }
                Rectangle {
                    id: reviewHost
                    anchors.fill: parent
                    color: AppTheme.surface
                    visible: false
                    Loader {
                        id: reviewLoader
                        objectName: "reviewLoader"
                        anchors.fill: parent
                        asynchronous: true
                        active: false
                        sourceComponent: reviewComponent
                        onLoaded: root.pageReady(UiState.reviewModule)
                        onStatusChanged: if (status === Loader.Error) root.pageFailed(UiState.reviewModule)
                    }
                }
                Rectangle {
                    id: ideasHost
                    anchors.fill: parent
                    color: AppTheme.surface
                    visible: false
                    Loader {
                        id: ideasLoader
                        objectName: "ideasLoader"
                        anchors.fill: parent
                        asynchronous: true
                        active: false
                        sourceComponent: ideasComponent
                        onLoaded: root.pageReady(UiState.ideasModule)
                        onStatusChanged: if (status === Loader.Error) root.pageFailed(UiState.ideasModule)
                    }
                }
                Text {
                    anchors.centerIn: parent
                    visible: projectLoader.status !== Loader.Ready
                    text: qsTr("正在打开…")
                    color: AppTheme.textTertiary
                    font.pixelSize: AppTheme.fontSizeBody
                }
            }

            Item {
                Layout.preferredWidth: root.dockWidth
                Layout.fillHeight: true
                visible: root.dockWidth > 0

                Loader {
                    anchors.fill: parent
                    asynchronous: true
                    active: UiState.aiVisible
                    sourceComponent: aiDockComponent
                }
                Item {
                    id: resizeHandle
                    objectName: "aiDockResizeHandle"
                    anchors.left: parent.left
                    anchors.top: parent.top
                    anchors.bottom: parent.bottom
                    width: AppTheme.spacingSm
                    Rectangle {
                        anchors.left: parent.left
                        anchors.leftMargin: AppTheme.spacingXs
                        anchors.verticalCenter: parent.verticalCenter
                        width: AppTheme.spacingXs
                        height: 48
                        radius: AppTheme.radiusXs
                        color: resizeArea.containsMouse || resizeArea.pressed
                               ? AppTheme.accent : AppTheme.outline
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
                            root.preferredDockWidth = root.constrainAiDockWidth(
                                startWidth + startX - currentX);
                        }
                        onReleased: root.resizingAi = false
                        onCanceled: root.resizingAi = false
                        onDoubleClicked: root.preferredDockWidth = root.aiDockDefaultWidth
                    }
                    DK.ToolTip {
                        parent: resizeHandle
                        x: resizeArea.mapToItem(resizeHandle, resizeArea.mouseX, resizeArea.mouseY).x + 16
                        y: resizeArea.mapToItem(resizeHandle, resizeArea.mouseX, resizeArea.mouseY).y + 16

                        visible: resizeArea.containsMouse && !resizeArea.pressed
                        text: qsTr("拖动调整 AI 工作台宽度；双击重置")
                    }
                }
            }
        }

        StatusBar {
            catalog: root.catalog
            visible: root.inProject && !root.applicationSettingsVisible
            Layout.fillWidth: true
            Layout.preferredHeight: 30
        }

        ApplicationSettingsPage {
            visible: root.applicationSettingsVisible
            Layout.fillWidth: true
            Layout.fillHeight: true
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
    Component { id: aiDockComponent; AiDock { editorPage: chapterLoader.item } }
}
