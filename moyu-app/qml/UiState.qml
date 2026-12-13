pragma Singleton

import QtQuick

QtObject {
    id: root

    readonly property int projectModule: 0

    readonly property int settingModule: 1

    readonly property int outlineModule: 2

    readonly property int chapterModule: 3

    readonly property int reviewModule: 4

    readonly property int ideasModule: 5

    readonly property int settingLore: 0

    readonly property int settingCharacters: 1

    readonly property int settingRelationships: 2

    readonly property int drawerClosed: 0

    readonly property int drawerOpen: 1

    property string module: "project"

    readonly property int moduleIndex: ["project", "setting", "outline", "chapter", "review", "ideas"].indexOf(module)

    readonly property int currentModule: Math.max(0, moduleIndex)

    readonly property string moduleTitle: module

    property string currentProjectId: ""

    property int outlineTier: 2

    property string outlineVolumeId: ""

    property int settingTab: 0

    property string settingLoreId: ""

    property string selectedChapterId: ""

    property string selectedCharacterId: ""

    property int outlineDrawerState: drawerClosed

    property bool railVisible: true

    property bool aiVisible: false

    property string readerChapterId: ""

    property var aiReferenceIds: []
    // AI dock can be unloaded when hidden; keep its in-memory sessions here.
    property var aiSessionsByProject: ({})
    property var aiActiveSessionByProject: ({})


    signal toastRequested(string message)
    signal formRequested(string kind, string context)
    signal confirmRequested(string kind, string id)
    signal readerRequested(string chapterId)
    signal castDialogRequested(string chapterId)
    signal referenceDialogRequested()
    signal formCompleted(string kind, string createdId)
    signal sourceRequested(string chapterId, string eventId)

    onCurrentProjectIdChanged: {
        aiReferenceIds = []
        outlineVolumeId = ""
        settingLoreId = ""
        selectedChapterId = ""
        selectedCharacterId = ""
        readerChapterId = ""
    }

    function notifyUser(message) { toastRequested(message) }

    function openEventSource(chapterId, eventId) {
        if (!chapterId || !eventId) return false
        selectedChapterId = chapterId
        module = "outline"
        sourceRequested(chapterId, eventId)
        return true
    }

    function requestConfirm(kind, id) { confirmRequested(kind, id) }

    function requestCastDialog(chapterId) {
        if (!chapterId) return false
        castDialogRequested(chapterId)
        return true
    }

    function requestReferenceDialog() {
        if (!currentProjectId) return false
        referenceDialogRequested()
        return true
    }

    function requestForm(kind, context) { formRequested(kind, context || "") }

    function requestReader(chapterId) {
        if (!chapterId) return false
        readerChapterId = chapterId
        readerRequested(chapterId)
        return true
    }

    function setOutlineContext(tier, volumeId) {
        outlineTier = tier >= 0 && tier <= 2 ? tier : 2
        outlineVolumeId = volumeId || ""
    }

    function setSettingContext(tab, loreId) {
        settingTab = tab >= settingLore && tab <= settingRelationships ? tab : settingLore
        settingLoreId = loreId || ""
    }
}
