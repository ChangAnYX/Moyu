import QtQuick
import QtQuick.Controls as QQC
import QtQuick.Layouts
import MoyuApp
import DesignKit as DK
Item {
    id: root
    objectName: "appLayout"
    signal appearanceRequested()
    property real sidebarWidth: AppController.railVisible
                                ? (width < 1320 ? 190 : 218) : 64
    property real dockWidth: AppController.aiVisible
                             ? (width < 1320 ? 290 : 320) : 0
    property string shownModule: "project"
    property string pendingCharacterProgressionId: ""
    property string pendingModule: ""
    property string stagedModule: ""
    property int stagedFrames: 0
    Behavior on sidebarWidth { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
    Behavior on dockWidth { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }

    function hostFor(module: string): Rectangle {
        switch (module) {
        case "setting": return settingsHost;
        case "outline": return outlineHost;
        case "chapter": return chapterHost;
        case "review": return reviewHost;
        case "ideas": return ideasHost;
        default: return projectHost;
        }
    }

    function loaderFor(module: string): Loader {
        switch (module) {
        case "setting": return settingsLoader;
        case "outline": return outlineLoader;
        case "chapter": return chapterLoader;
        case "review": return reviewLoader;
        case "ideas": return ideasLoader;
        default: return projectLoader;
        }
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

    function requestPage(module: string): void {
        if (module === shownModule) {
            pendingModule = "";
            if (stagedModule !== "")
                hostFor(stagedModule).visible = false;
            stagedModule = "";
            pageReveal.stop();
            return;
        }
        if (stagedModule !== "" && stagedModule !== module) {
            hostFor(stagedModule).visible = false;
            stagedModule = "";
            pageReveal.stop();
        }
        pendingModule = module;
        const incoming = loaderFor(module);
        incoming.active = true;
        if (incoming.status === Loader.Ready)
            pageReady(module);
        else if (incoming.status === Loader.Error)
            pageFailed(module);
    }

    function pageReady(module: string): void {
        if (module !== pendingModule || module === shownModule
                || stagedModule === module)
            return;
        // Render the new page behind the current opaque page before revealing it.
        const incoming = hostFor(module);
        incoming.z = 0;
        incoming.visible = true;
        hostFor(shownModule).z = 1;
        stagedModule = module;
        stagedFrames = 0;
        pageReveal.start();
    }

    function completePage(): void {
        if (stagedModule === "" || stagedModule !== pendingModule
                || loaderFor(stagedModule).status !== Loader.Ready)
            return;
        const outgoing = hostFor(shownModule);
        const incoming = hostFor(stagedModule);
        outgoing.visible = false;
        outgoing.z = 0;
        incoming.z = 1;
        incoming.forceActiveFocus();
        shownModule = stagedModule;
        pendingModule = "";
        stagedModule = "";
    }

    function pageFailed(module: string): void {
        if (module !== pendingModule)
            return;
        pendingModule = "";
        AppController.module = shownModule;
        AppController.notifyUser("页面打开失败，已保留当前页面");
    }

    Component.onCompleted: root.requestPage(AppController.module)
    FrameAnimation {
        id: pageReveal
        onTriggered: {
            if (root.stagedModule === "") {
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
        // Incubate one page at a time while navigation is idle.
        interval: 180
        repeat: true
        running: true
        onTriggered: {
            if (projectLoader.status !== Loader.Ready || root.pendingModule !== "")
                return;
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
        function onModuleChanged(): void { root.requestPage(AppController.module) }
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 0
        TitleBar {
            Layout.fillWidth: true
            Layout.preferredHeight: 42
            onAppearanceRequested: root.appearanceRequested()
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 0
            LeftSideBar {
                // activeModule: AppController.module
                activeIndex: AppController.moduleIndex
                compact: !AppController.railVisible
                Layout.preferredWidth: root.sidebarWidth
                Layout.minimumWidth: 64
                Layout.maximumWidth: 218
                Layout.fillHeight: true
                onModuleSelected: module => AppController.module = module
                onProjectSelected: id => AppController.selectProject(id)
                onExpandRequested: AppController.railVisible = true
                border.width:0
            }
            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                Rectangle {
                    id: projectHost
                    anchors.fill: parent
                    color: DK.Theme.background
                    z: 1
                    visible: true
                    Loader {
                        id: projectLoader
                        objectName: "projectLoader"
                        anchors.fill: parent
                        asynchronous: true
                        active: true
                        sourceComponent: projectComponent
                        onLoaded: root.pageReady("project")
                        onStatusChanged: if (status === Loader.Error) root.pageFailed("project")
                    }
                }
                Rectangle {
                    id: settingsHost
                    anchors.fill: parent
                    color: DK.Theme.background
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
                            root.pageReady("setting");
                        }
                        onStatusChanged: if (status === Loader.Error) root.pageFailed("setting")
                    }
                }
                Rectangle {
                    id: outlineHost
                    anchors.fill: parent
                    color: DK.Theme.background
                    visible: false
                    Loader {
                        id: outlineLoader
                        objectName: "outlineLoader"
                        anchors.fill: parent
                        asynchronous: true
                        active: false
                        sourceComponent: outlineComponent
                        onLoaded: root.pageReady("outline")
                        onStatusChanged: if (status === Loader.Error) root.pageFailed("outline")
                    }
                }
                Rectangle {
                    id: chapterHost
                    anchors.fill: parent
                    color: DK.Theme.background
                    visible: false
                    Loader {
                        id: chapterLoader
                        objectName: "chapterLoader"
                        anchors.fill: parent
                        asynchronous: true
                        active: false
                        sourceComponent: chapterComponent
                        onLoaded: root.pageReady("chapter")
                        onStatusChanged: if (status === Loader.Error) root.pageFailed("chapter")
                    }
                }
                Rectangle {
                    id: reviewHost
                    anchors.fill: parent
                    color: DK.Theme.background
                    visible: false
                    Loader {
                        id: reviewLoader
                        objectName: "reviewLoader"
                        anchors.fill: parent
                        asynchronous: true
                        active: false
                        sourceComponent: reviewComponent
                        onLoaded: root.pageReady("review")
                        onStatusChanged: if (status === Loader.Error) root.pageFailed("review")
                    }
                }
                Rectangle {
                    id: ideasHost
                    anchors.fill: parent
                    color: DK.Theme.background
                    visible: false
                    Loader {
                        id: ideasLoader
                        objectName: "ideasLoader"
                        anchors.fill: parent
                        asynchronous: true
                        active: false
                        sourceComponent: ideasComponent
                        onLoaded: root.pageReady("ideas")
                        onStatusChanged: if (status === Loader.Error) root.pageFailed("ideas")
                    }
                }
                Text {
                    anchors.centerIn: parent
                    visible: projectLoader.status !== Loader.Ready
                    text: "正在打开…"
                    color: DK.Theme.dim
                    font.pixelSize: 12
                }
            }
            Loader {
                Layout.preferredWidth: root.dockWidth
                Layout.minimumWidth: 0
                Layout.maximumWidth: 320
                Layout.fillHeight: true
                visible: root.dockWidth > 0
                asynchronous: true
                active: AppController.aiVisible
                sourceComponent: aiDockComponent
            }
        }
    }

    Component { id: projectComponent; ProjectPage {
        onPersonProgressionRequested: id => root.showCharacterProgression(id)
    } }
    Component { id: settingsComponent; SettingsPage {  } }
    Component { id: outlineComponent; OutlinePage {  } }
    Component { id: chapterComponent; ChapterPage {  } }
    Component { id: reviewComponent; ReviewPage {  } }
    Component { id: ideasComponent; IdeasPage {  } }
    Component { id: aiDockComponent; AiDock {  } }
}
