pragma Singleton

import QtQuick

QtObject {
    id: root

    // Temporary presentation state while the old application controller is removed.
    readonly property int ProjectModule: 0
    readonly property int SettingModule: 1
    readonly property int OutlineModule: 2
    readonly property int ChapterModule: 3
    readonly property int ReviewModule: 4
    readonly property int IdeasModule: 5
    readonly property int SettingLore: 0
    readonly property int SettingCharacters: 1
    readonly property int SettingRelationships: 2
    readonly property int DrawerClosed: 0
    readonly property int DrawerOpen: 1

    property string module: "project"
    readonly property int moduleIndex: ["project", "setting", "outline", "chapter", "review", "ideas"].indexOf(module)
    readonly property int currentModule: Math.max(0, moduleIndex)
    readonly property string moduleTitle: module
    property string currentProjectId: ""
    property string selectedChapterId: ""
    property string selectedCharacterId: ""
    property int outlineDrawerState: DrawerClosed
    property bool railVisible: true
    property bool aiVisible: false
    property bool importantVersionsOnly: false
    property int chapterVolumeFilterIndex: 0

    readonly property string projectTitle: ""
    readonly property string projectGenre: ""
    readonly property string projectTheme: ""
    readonly property string projectPov: ""
    readonly property string projectStyle: ""
    readonly property string projectSynopsis: ""
    readonly property string projectRules: ""
    property string masterOutline: ""
    readonly property string chapterTitle: ""
    readonly property string chapterBody: ""
    readonly property string chapterStatus: ""
    readonly property string readerChapterId: ""
    readonly property string aiObjectLabel: ""
    readonly property string aiReferenceSummary: ""
    readonly property string comparisonLeftId: ""
    readonly property string comparisonRightId: ""
    readonly property string comparisonMessage: ""

    readonly property int chapterCount: 0
    readonly property int characterCount: 0
    readonly property int loreCount: 0
    readonly property int reviewCount: 0
    readonly property int draftCount: 0
    readonly property int finalCount: 0
    readonly property int versionCount: 0
    readonly property int selectedVersionCount: 0
    readonly property int currentChapterNumber: 0
    readonly property int currentChapterWords: 0
    readonly property int totalWords: 0
    readonly property int storyRevision: 0
    readonly property bool comparisonBusy: false
    readonly property bool comparisonReady: false
    readonly property var volumeTitles: []
    readonly property var loreCategoryCounts: ({})
    readonly property var castDialog: ({ active: false, choices: [], selectedIds: [] })
    readonly property var referenceDialog: ({ active: false, choices: [], scopes: [], filters: [] })
    readonly property var candidate: ({})

    signal toastRequested(string message)
    signal formRequested(string kind, string context)
    signal confirmRequested(string kind, string id)
    signal readerRequested(string chapterId)
    signal castDialogRequested()
    signal referenceDialogRequested()
    signal selectedChapterChanged()
    signal selectedCharacterChanged()
    signal storyChanged()
    signal projectChanged()
    signal readerChapterChanged()
    signal formCompleted(string kind, string createdId)
    signal volumeRemoved(string id, string replacementId)
    signal outlineRevealReady(int row)
    signal sourceRequested(string chapterId, string eventId)
    signal loreRemoved(string id)

    onCurrentProjectIdChanged: projectChanged()

    function projects() { return [] }
    function volumes() { return [] }
    function chapters() { return [] }
    function scenesForChapter() { return [] }
    function changeProposals() { return [] }
    function storyEvents() { return [] }
    function eventChanges() { return [] }
    function storyNodes() { return [] }
    function relationTypes() { return [] }
    function importantItems() { return [] }
    function castChoices() { return [] }
    function sceneCastChoices() { return [] }
    function referenceChoices() { return [] }
    function filteredCharacters() { return [] }
    function filteredLore() { return [] }
    function outlineRows() { return [] }
    function versions() { return [] }
    function visibleVersions() { return [] }
    function versionDiffRows() { return [] }

    function chapterAt() { return ({}) }
    function chapterById() { return ({}) }
    function characterById() { return ({}) }
    function characterProgression() { return ({}) }
    function characterState() { return ({}) }
    function dashboardData() { return ({}) }
    function formDefinition() { return ({ fields: [] }) }
    function loreAt() { return ({}) }
    function loreById() { return ({}) }
    function loreState() { return ({}) }
    function previewCastChoice() { return ({}) }
    function previewChange() { return ({ valid: false, error: "" }) }
    function previewReferenceChoice() { return ({}) }
    function relationState() { return ({}) }
    function versionAt() { return ({}) }
    function versionById() { return ({}) }
    function volumeAt() { return ({}) }
    function volumeById() { return ({}) }
    function versionIndexById() { return -1 }

    function addBeat() { return "" }
    function addCastNpc() { return "" }
    function addInteraction() { return "" }
    function addScene() { return "" }
    function createRelationType() { return "" }
    function saveChangeProposal() { return "" }
    function generateCandidate() { return "" }
    function confirmChange() { return false }
    function confirmDefinition() { return false }
    function moveChapter() { return false }
    function moveEvent() { return false }
    function removeBeat() { return false }
    function removeInteraction() { return false }
    function removeScene() { return false }
    function revokeEvent() { return false }

    function applyCandidate() {}
    function beginNewNpc() {}
    function clearReferenceChoices() {}
    function compareLatestVersions() {}
    function compareSelectedVersions() {}
    function confirmAction() {}
    function confirmCastDialog() {}
    function confirmReferenceDialog() {}
    function continueWriting() {}
    function discardCastDialog() {}
    function discardProposal() {}
    function discardReferenceDialog() {}
    function notifyUser() {}
    function openEventSource() {}
    function promoteCastNpc() {}
    function removeCastChoiceFromChapter() {}
    function requestCastDialog() {}
    function requestConfirm() {}
    function requestForm() {}
    function requestMoveBeat() {}
    function requestReader() {}
    function requestReferenceDialog() {}
    function revealSelectedChapterInOutline() {}
    function selectAllVisibleReferences() {}
    function selectProject(id) { currentProjectId = id }
    function selectVersionForComparison() {}
    function setCastFilter() {}
    function setCastNpcField() {}
    function setCastSearch() {}
    function setChapterSearch() {}
    function setChapterStatus() {}
    function setChapterVolumeFilter() {}
    function setCharacterSearch() {}
    function setLoreCategory() {}
    function setLoreSearch() {}
    function setOutlineContext() {}
    function setProjectField() {}
    function setReferenceBodyMode() {}
    function setReferenceFilter() {}
    function setReferenceScope() {}
    function setReferenceSearch() {}
    function setSettingContext() {}
    function stepReader() {}
    function submitForm() {}
    function toggleCastChoice() {}
    function toggleInteractionRelation() {}
    function toggleReferenceChoice() {}
    function toggleSceneCast() {}
    function toggleVolumeCollapsed() {}
    function updateBeat() {}
    function updateChapterBody() {}
    function updateChapterField() {}
    function updateCharacterField() {}
    function updateInteraction() {}
    function updateLoreField() {}
    function updateRelationField() {}
    function updateSceneField() {}
    function updateVolumeField() {}
}
