pragma Singleton

import QtQuick
import "state"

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


    readonly property ProjectState project: ProjectState { app: root }
    readonly property WritingState writing: WritingState { app: root }
    readonly property StoryDomainState story: StoryDomainState { app: root }
    readonly property TimelineState timeline: TimelineState { app: root }

    signal toastRequested(string message)
    signal formRequested(string kind, string context)
    signal confirmRequested(string kind, string id)
    signal readerRequested(string chapterId)
    signal castDialogRequested(string chapterId)
    signal referenceDialogRequested()
    signal selectedChapterChanged()
    signal selectedCharacterChanged()
    signal projectContextChanged()
    signal readerChapterChanged()
    signal formCompleted(string kind, string createdId)
    signal volumeRemoved(string id, string replacementId)
    signal sourceRequested(string chapterId, string eventId)
    signal loreRemoved(string id)

    onCurrentProjectIdChanged: {
        aiReferenceIds = []
        outlineVolumeId = ""
        settingLoreId = ""
        root.writing.reloadWriting()
        root.story.reloadStory()
        root.timeline.reloadTimeline()
        projectContextChanged()
    }
    onSelectedChapterIdChanged: {
        selectedChapterChanged()
    }
    onSelectedCharacterIdChanged: selectedCharacterChanged()
    Component.onCompleted: root.project.reloadProjects()

    function continueWriting() {
        if (!root.writing.chapterRows.some(row => row.id === selectedChapterId))
            selectedChapterId = root.writing.orderedChapters()[0]?.id || ""
        module = selectedChapterId ? "chapter" : "outline"
    }

    function notifyUser(message) { toastRequested(message) }

    function openEventSource(chapterId, eventId) {
        if (!root.writing.chapterRows.some(row => row.id === chapterId)
                || !root.timeline.eventRows.some(row => row.id === eventId && row.chapter_id === chapterId))
            return false
        selectedChapterId = chapterId
        module = "outline"
        sourceRequested(chapterId, eventId)
        return true
    }

    function requestConfirm(kind, id) { confirmRequested(kind, id) }

    function requestCastDialog(chapterId) {
        if (!root.writing.chapterById(chapterId).id) return false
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
        if (!root.writing.chapterById(chapterId).id) return false
        readerChapterId = chapterId
        readerRequested(chapterId)
        readerChapterChanged()
        return true
    }

    function setOutlineContext(tier, volumeId) {
        outlineTier = tier >= 0 && tier <= 2 ? tier : 2
        outlineVolumeId = root.writing.volumeRows.some(row => row.id === volumeId) ? volumeId : ""
    }

    function setSettingContext(tab, loreId) {
        settingTab = tab >= settingLore && tab <= settingRelationships ? tab : settingLore
        settingLoreId = root.story.loreRows.some(row => row.id === loreId) ? loreId : ""
    }

    function stepReader(direction) {
        const chapters = root.writing.orderedChapters()
        const index = chapters.findIndex(row => row.id === readerChapterId)
        const next = chapters[index + direction]
        if (!next) return false
        readerChapterId = next.id
        readerChapterChanged()
        return true
    }
}
