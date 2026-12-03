#pragma once

#include <QObject>
#include <QHash>
#include <QPair>
#include <QSet>
#include <QTimer>
#include <QVariantList>
#include <QVector>
#include <QtGlobal>
#include <QtQmlIntegration/qqmlintegration.h>
#include <QtQml/qqml.h>
#include "ui/models/listmodel.h"
#include "ui/models/filteredlistmodel.h"
#include "storytimeline.h"
#include "service/store/Store.h"

class QQmlEngine;
class QJSEngine;

class AppController final : public QObject
{
    Q_OBJECT
public:
    enum Module { ProjectModule, SettingModule, OutlineModule, ChapterModule, ReviewModule, IdeasModule };
    Q_ENUM(Module)
    enum SettingTab { SettingLore, SettingCharacters, SettingRelationships };
    Q_ENUM(SettingTab)
    enum OutlineDrawerState { DrawerClosed, DrawerOpen };
    Q_ENUM(OutlineDrawerState)
private:
    Q_PROPERTY(QString module READ module WRITE setModule NOTIFY moduleChanged)
    Q_PROPERTY(Module currentModule READ currentModule WRITE setCurrentModule NOTIFY moduleChanged)
    Q_PROPERTY(int moduleIndex READ moduleIndex NOTIFY moduleChanged)
    Q_PROPERTY(QString moduleTitle READ moduleTitle NOTIFY moduleChanged)
    Q_PROPERTY(QString projectTitle READ projectTitle NOTIFY projectChanged)
    Q_PROPERTY(QString currentProjectId READ currentProjectId NOTIFY projectChanged)
    Q_PROPERTY(int currentProjectIndex READ currentProjectIndex NOTIFY projectChanged)
    Q_PROPERTY(QString projectGenre READ projectGenre NOTIFY projectChanged)
    Q_PROPERTY(QString projectSynopsis READ projectSynopsis NOTIFY projectChanged)
    Q_PROPERTY(QString projectPov READ projectPov NOTIFY projectChanged)
    Q_PROPERTY(QString projectStyle READ projectStyle NOTIFY projectChanged)
    Q_PROPERTY(QString projectTheme READ projectTheme NOTIFY projectChanged)
    Q_PROPERTY(QString projectRules READ projectRules NOTIFY projectChanged)
    Q_PROPERTY(QString masterOutline READ masterOutline WRITE setMasterOutline NOTIFY projectChanged)
    Q_PROPERTY(QVariantList archivedProjects READ archivedProjects NOTIFY projectChanged)
    Q_PROPERTY(QString chapterBody READ chapterBody NOTIFY selectedChapterChanged)
    Q_PROPERTY(QString chapterTitle READ chapterTitle NOTIFY selectedChapterChanged)
    Q_PROPERTY(QString chapterStatus READ chapterStatus NOTIFY selectedChapterChanged)
    Q_PROPERTY(int currentChapterNumber READ currentChapterNumber NOTIFY selectedChapterChanged)
    Q_PROPERTY(QString characterName READ characterName NOTIFY selectedCharacterChanged)
    Q_PROPERTY(QString characterBio READ characterBio NOTIFY selectedCharacterChanged)
    Q_PROPERTY(QString selectedChapterId READ selectedChapterId WRITE setSelectedChapterId NOTIFY selectedChapterChanged)
    Q_PROPERTY(QString selectedCharacterId READ selectedCharacterId WRITE setSelectedCharacterId NOTIFY selectedCharacterChanged)
    Q_PROPERTY(QString candidate READ candidate NOTIFY candidateChanged)
    Q_PROPERTY(bool railVisible READ railVisible WRITE setRailVisible NOTIFY railVisibleChanged)
    Q_PROPERTY(bool aiVisible READ aiVisible WRITE setAiVisible NOTIFY aiVisibleChanged)
    Q_PROPERTY(OutlineDrawerState outlineDrawerState READ outlineDrawerState WRITE setOutlineDrawerState NOTIFY outlineDrawerStateChanged)
    Q_PROPERTY(int totalWords READ totalWords NOTIFY totalWordsChanged)
    Q_PROPERTY(int currentChapterWords READ currentChapterWords NOTIFY chapterWordsChanged)
    Q_PROPERTY(int versionCount READ versionCount NOTIFY versionsChanged)
    Q_PROPERTY(int selectedVersionCount READ selectedVersionCount NOTIFY versionsChanged)
    Q_PROPERTY(bool importantVersionsOnly READ importantVersionsOnly WRITE setImportantVersionsOnly NOTIFY versionFilterChanged)
    Q_PROPERTY(QString comparisonLeftId READ comparisonLeftId NOTIFY versionComparisonChanged)
    Q_PROPERTY(QString comparisonRightId READ comparisonRightId NOTIFY versionComparisonChanged)
    Q_PROPERTY(QString comparisonMessage READ comparisonMessage NOTIFY versionComparisonChanged)
    Q_PROPERTY(bool comparisonReady READ comparisonReady NOTIFY versionComparisonChanged)
    Q_PROPERTY(bool comparisonBusy READ comparisonBusy NOTIFY versionComparisonChanged)
    Q_PROPERTY(int chapterCount READ chapterCount NOTIFY projectChanged)
    Q_PROPERTY(int draftCount READ draftCount NOTIFY chapterStatsChanged)
    Q_PROPERTY(int reviewCount READ reviewCount NOTIFY chapterStatsChanged)
    Q_PROPERTY(int finalCount READ finalCount NOTIFY chapterStatsChanged)
    Q_PROPERTY(int characterCount READ characterCount NOTIFY projectChanged)
    Q_PROPERTY(int selectedRelationCount READ selectedRelationCount NOTIFY selectedRelationsChanged)
    Q_PROPERTY(QVariantList relationTargets READ relationTargets NOTIFY selectedCharacterChanged)
    Q_PROPERTY(int loreCount READ loreCount NOTIFY projectChanged)
    Q_PROPERTY(int volumeCount READ volumeCount NOTIFY projectChanged)
    Q_PROPERTY(QStringList volumeTitles READ volumeTitles NOTIFY volumesChanged)
    Q_PROPERTY(int chapterVolumeFilterIndex READ chapterVolumeFilterIndex NOTIFY chapterVolumeFilterChanged)
    Q_PROPERTY(bool canUndoChapterMove READ canUndoChapterMove NOTIFY chapterMoveAvailabilityChanged)
    Q_PROPERTY(QVariantMap loreCategoryCounts READ loreCategoryCounts NOTIFY loreCategoriesChanged)
    Q_PROPERTY(QString readerChapterId READ readerChapterId NOTIFY readerChapterChanged)
    Q_PROPERTY(QVariantMap castDialog READ castDialog NOTIFY castDialogChanged)
    Q_PROPERTY(QVariantMap referenceDialog READ referenceDialog NOTIFY referenceDialogChanged)
    Q_PROPERTY(QString aiObjectLabel READ aiObjectLabel NOTIFY aiContextChanged)
    Q_PROPERTY(QString aiReferenceSummary READ aiReferenceSummary NOTIFY aiContextChanged)
    Q_PROPERTY(QString writingPosition READ writingPosition NOTIFY aiContextChanged)
    Q_PROPERTY(int storyRevision READ storyRevision NOTIFY storyRevisionChanged)
    Q_PROPERTY(int ideaCount READ ideaCount NOTIFY ideasChanged)
public:
    explicit AppController(QObject *parent = nullptr);
    ~AppController() override;
    QString module() const;
    Module currentModule() const { return m_module; }
    int moduleIndex() const;
    QString moduleTitle() const;
    void setModule(const QString &value);
    void setCurrentModule(Module value);
    int currentProjectIndex() const { return m_projects.indexOf(m_project.value("id").toString()); }
    QString currentProjectId() const { return m_project.value("id").toString(); }
    QString projectTitle() const { return m_project.value("title").toString(); }
    QString projectGenre() const { return m_project.value("genre").toString(); }
    QString projectSynopsis() const { return m_project.value("synopsis").toString(); }
    QString projectPov() const { return m_project.value("pov").toString(); }
    QString projectStyle() const { return m_project.value("style").toString(); }
    QString projectTheme() const { return m_project.value("theme").toString(); }
    QString projectRules() const { return m_project.value("rules").toString(); }
    QString masterOutline() const { return m_project.value("master").toString(); }
    void setMasterOutline(const QString &value);
    QString selectedChapterId() const { return m_selectedChapterId; }
    QString selectedCharacterId() const { return m_selectedCharacterId; }
    QString candidate() const { return m_candidate; }
    bool railVisible() const { return m_railVisible; }
    bool aiVisible() const { return m_aiVisible; }
    OutlineDrawerState outlineDrawerState() const { return m_outlineDrawerState; }
    int totalWords() const { return m_totalWords; }
    int currentChapterWords() const { return m_chapterWordCounts.value(m_selectedChapterId); }
    int versionCount() const;
    int selectedVersionCount() const { return m_versions.rowCount(); }
    bool importantVersionsOnly() const { return m_importantVersionsOnly; }
    QString comparisonLeftId() const { return m_comparisonLeftId; }
    QString comparisonRightId() const { return m_comparisonRightId; }
    QString comparisonMessage() const { return m_comparisonMessage; }
    bool comparisonReady() const { return m_comparisonReady; }
    bool comparisonBusy() const { return m_comparisonBusy; }
    int chapterCount() const { return m_chapters.rowCount(); }
    int draftCount() const;
    int reviewCount() const;
    int finalCount() const;
    int characterCount() const { return m_characters.rowCount(); }
    int selectedRelationCount() const { return m_selectedRelations.rowCount(); }
    QVariantList relationTargets() const;
    int loreCount() const { return m_lore.rowCount(); }
    int volumeCount() const { return m_volumes.rowCount(); }
    QStringList volumeTitles() const;
    int chapterVolumeFilterIndex() const;
    bool canUndoChapterMove() const { return !m_chapterMoveHistory.isEmpty(); }
    QVariantMap loreCategoryCounts() const;
    QString readerChapterId() const { return m_readerChapterId; }

    Q_INVOKABLE QAbstractItemModel *projects() { return &m_projects; }
    QVariantList archivedProjects() const;
    Q_INVOKABLE QAbstractItemModel *chapters() { return &m_chapters; }
    Q_INVOKABLE QAbstractItemModel *volumes() { return &m_volumes; }
    Q_INVOKABLE QAbstractItemModel *filteredLore() { return &m_filteredLore; }
    Q_INVOKABLE QAbstractItemModel *filteredCharacters() { return &m_filteredCharacters; }
    Q_INVOKABLE QAbstractItemModel *selectedRelations() { return &m_selectedRelations; }
    Q_INVOKABLE QAbstractItemModel *outlineRows() { return &m_outlineRows; }
    Q_INVOKABLE QAbstractItemModel *versions() { return &m_versions; }
    Q_INVOKABLE QAbstractItemModel *visibleVersions() { return &m_visibleVersions; }
    Q_INVOKABLE QAbstractItemModel *castChoices() { return &m_castChoices; }
    Q_INVOKABLE QAbstractItemModel *referenceChoices() { return &m_referenceChoices; }
    Q_INVOKABLE QAbstractItemModel *versionDiffRows() { return &m_versionDiffRows; }
    Q_INVOKABLE QVariantMap chapterAt(int index) const { return m_chapters.itemAt(index); }
    Q_INVOKABLE QVariantMap chapterById(const QString &id) const;
    Q_INVOKABLE QVariantMap volumeAt(int index) const { return m_volumes.itemAt(index); }
    Q_INVOKABLE QVariantMap volumeById(const QString &id) const;
    Q_INVOKABLE int volumeIndexById(const QString &id) const { return m_volumes.indexOf(id); }
    Q_INVOKABLE QVariantMap loreAt(int index) const { return m_lore.itemAt(index); }
    Q_INVOKABLE QVariantMap characterById(const QString &id) const;
    Q_INVOKABLE QVariantMap loreById(const QString &id) const;
    Q_INVOKABLE QVariantMap versionAt(int index) const { return m_versions.itemAt(index); }
    Q_INVOKABLE QVariantMap versionById(const QString &id) const { return m_versions.itemAt(m_versions.indexOf(id)); }
    Q_INVOKABLE int versionIndexById(const QString &id) const { return m_versions.indexOf(id); }
    Q_INVOKABLE int volumeChapterCount(const QString &volumeId) const;

    Q_INVOKABLE void setProjectField(const QString &field, const QString &value);
    Q_INVOKABLE void createProject();
    Q_INVOKABLE void selectProject(const QString &id);
    Q_INVOKABLE void restoreProject(const QString &id);
    Q_INVOKABLE void setSelectedChapterId(const QString &id);
    Q_INVOKABLE void setSelectedCharacterId(const QString &id);
    Q_INVOKABLE void updateChapterField(const QString &field, const QString &value);
    Q_INVOKABLE QString chapterBody() const;
    Q_INVOKABLE QString chapterTitle() const;
    Q_INVOKABLE QString chapterStatus() const;
    int currentChapterNumber() const { return selectedChapter().value("number").toInt(); }
    Q_INVOKABLE QString characterName() const;
    Q_INVOKABLE QString characterBio() const;
    Q_INVOKABLE void updateChapterBody(const QString &body);
    Q_INVOKABLE void setChapterStatus(const QString &status);
    Q_INVOKABLE QString createVolume();
    Q_INVOKABLE void updateVolumeField(const QString &id, const QString &field, const QString &value);
    Q_INVOKABLE void updateLoreField(const QString &id, const QString &field, const QString &value);
    Q_INVOKABLE void updateCharacterField(const QString &id, const QString &field, const QString &value);
    Q_INVOKABLE void addRelation(const QString &targetId, const QString &label, const QString &note);
    Q_INVOKABLE void updateRelationField(const QString &id, const QString &field, const QString &value);
    Q_INVOKABLE void removeRelation(const QString &id);
    Q_INVOKABLE void generateCandidate(const QString &instruction);
    Q_INVOKABLE void clearCandidate();
    Q_INVOKABLE void applyCandidate(const QString &text);
    Q_INVOKABLE void addVersion(const QString &label);
    Q_INVOKABLE void restoreVersion(const QString &versionId);
    void setImportantVersionsOnly(bool value);
    Q_INVOKABLE void selectVersionForComparison(const QString &versionId, bool left);
    Q_INVOKABLE void compareSelectedVersions();
    Q_INVOKABLE void compareLatestVersions();
    Q_INVOKABLE void requestForm(const QString &kind, const QString &context);
    Q_INVOKABLE void submitForm(const QString &kind, const QVariantMap &values, const QString &context);
    Q_INVOKABLE void requestConfirm(const QString &kind, const QString &id);
    Q_INVOKABLE void confirmAction(const QString &kind, const QString &id);
    Q_INVOKABLE void requestReader(const QString &chapterId);
    Q_INVOKABLE void stepReader(int direction);
    Q_INVOKABLE void continueWriting();
    Q_INVOKABLE void setLoreSearch(const QString &query) { m_filteredLore.setQuery(query); }
    Q_INVOKABLE void setLoreCategory(const QString &category) { m_filteredLore.setCategory(category); }
    Q_INVOKABLE void setCharacterSearch(const QString &query) { m_filteredCharacters.setQuery(query); }
    Q_INVOKABLE void setChapterSearch(const QString &query);
    Q_INVOKABLE void setChapterVolumeFilter(const QString &volume);
    Q_INVOKABLE void toggleVolumeCollapsed(const QString &volumeId);
    Q_INVOKABLE int revealSelectedChapterInOutline();
    Q_INVOKABLE bool moveChapter(const QString &chapterId, const QString &volumeId,
                                const QString &anchorChapterId = {}, bool after = true);
    Q_INVOKABLE bool undoChapterMove();
    Q_INVOKABLE QVariantMap formDefinition(const QString &kind, const QString &context) const;
    Q_INVOKABLE QVariantMap confirmDefinition(const QString &kind, const QString &id) const;
    Q_INVOKABLE void notifyUser(const QString &message) { emit toastRequested(message); }
    QVariantMap castDialog() const;
    QVariantMap referenceDialog() const;
    QString aiObjectLabel() const;
    QString aiReferenceSummary() const;
    int storyRevision() const { return m_storyRevision; }
    int ideaCount() const { return m_ideas.size(); }
    Q_INVOKABLE QVariantList ideas() const;
    Q_INVOKABLE QVariantMap ideaById(const QString &id) const;
    Q_INVOKABLE QString saveIdea(const QVariantMap &values);
    Q_INVOKABLE bool removeIdea(const QString &id);
    Q_INVOKABLE QVariantMap dashboardData() const;
    Q_INVOKABLE QVariantList storyNodes() const;
    Q_INVOKABLE QVariantList relationTypes() const;
    Q_INVOKABLE QVariantList importantItems() const;
    Q_INVOKABLE QVariantList scenesForChapter(const QString &chapterId) const;
    Q_INVOKABLE QVariantList sceneCastChoices(const QString &chapterId, const QString &sceneId) const;
    Q_INVOKABLE QVariantList storyEvents(const QString &type = {}, const QString &id = {}) const;
    Q_INVOKABLE QVariantList eventChanges(const QString &chapterId, const QString &eventId) const;
    Q_INVOKABLE QVariantList changeProposals(const QString &chapterId) const;
    Q_INVOKABLE QVariantMap characterState(const QString &id, const QVariantMap &point) const;
    Q_INVOKABLE QVariantMap characterProgression(const QString &id) const;
    Q_INVOKABLE QVariantMap loreState(const QString &id, const QVariantMap &point) const;
    Q_INVOKABLE QVariantMap relationState(const QString &id, const QVariantMap &point) const;
    Q_INVOKABLE QVariantMap itemState(const QString &id, const QVariantMap &point) const;
    Q_INVOKABLE QVariantMap previewChange(const QString &chapterId, const QVariantMap &draft) const;
    Q_INVOKABLE QString saveChangeProposal(const QString &chapterId, const QVariantMap &draft);
    Q_INVOKABLE bool confirmChange(const QString &chapterId, const QVariantMap &draft);
    Q_INVOKABLE bool confirmProposal(const QString &chapterId, const QString &proposalId);
    Q_INVOKABLE void discardProposal(const QString &chapterId, const QString &proposalId);
    Q_INVOKABLE bool revokeEvent(const QString &chapterId, const QString &eventId);
    Q_INVOKABLE bool moveEvent(const QString &chapterId, const QString &eventId, int direction);
    Q_INVOKABLE QString addScene(const QString &chapterId);
    Q_INVOKABLE void updateSceneField(const QString &chapterId, const QString &sceneId,
                                      const QString &field, const QString &value);
    Q_INVOKABLE void toggleSceneCast(const QString &chapterId, const QString &sceneId,
                                     const QString &characterId, bool selected);
    Q_INVOKABLE bool removeScene(const QString &chapterId, const QString &sceneId);
    Q_INVOKABLE QString addBeat(const QString &chapterId, const QString &sceneId);
    Q_INVOKABLE void updateBeat(const QString &chapterId, const QString &sceneId,
                                const QString &beatId, const QString &text);
    Q_INVOKABLE void requestMoveBeat(const QString &chapterId, const QString &sceneId,
                                     const QString &beatId, int direction);
    Q_INVOKABLE bool moveBeat(const QString &chapterId, const QString &sceneId,
                              const QString &beatId, int direction);
    Q_INVOKABLE bool removeBeat(const QString &chapterId, const QString &sceneId, const QString &beatId);
    Q_INVOKABLE QString addInteraction(const QString &chapterId, const QString &sceneId);
    Q_INVOKABLE void updateInteraction(const QString &chapterId, const QString &sceneId,
                                       const QString &interactionId, const QString &text);
    Q_INVOKABLE void toggleInteractionRelation(const QString &chapterId, const QString &sceneId,
                                                const QString &interactionId, const QString &relationId, bool selected);
    Q_INVOKABLE void removeInteraction(const QString &chapterId, const QString &sceneId, const QString &interactionId);
    Q_INVOKABLE QString createRelationType(const QVariantMap &values);
    Q_INVOKABLE QString addImportantItem(const QString &characterId, const QString &name,
                                         const QString &note, bool initiallyHeld);
    Q_INVOKABLE QString addCapability(const QString &characterId, const QString &name,
                                      const QString &note, bool initiallyUnlocked);
    Q_INVOKABLE void openEventSource(const QString &chapterId, const QString &eventId);
    Q_INVOKABLE void requestCastDialog(const QString &chapterId);
    Q_INVOKABLE void discardCastDialog();
    Q_INVOKABLE bool confirmCastDialog();
    Q_INVOKABLE void setCastFilter(const QString &filter);
    Q_INVOKABLE void setCastSearch(const QString &query);
    Q_INVOKABLE void toggleCastChoice(const QString &id, bool selected);
    Q_INVOKABLE void previewCastChoice(const QString &id);
    Q_INVOKABLE void beginNewNpc();
    Q_INVOKABLE void setCastNpcField(const QString &field, const QString &value);
    Q_INVOKABLE bool addCastNpc();
    Q_INVOKABLE void promoteCastNpc();
    Q_INVOKABLE void removeCastChoiceFromChapter();
    Q_INVOKABLE void setSettingContext(SettingTab tab, const QString &loreId);
    Q_INVOKABLE void setOutlineContext(int tier, const QString &volumeId);
    QString writingPosition() const;
    Q_INVOKABLE QVariantList writingPositionOptions() const;
    Q_INVOKABLE void setWritingPosition(const QString &positionId);
    Q_INVOKABLE void requestReferenceDialog();
    Q_INVOKABLE void discardReferenceDialog();
    Q_INVOKABLE bool confirmReferenceDialog();
    Q_INVOKABLE void setReferenceFilter(const QString &filter);
    Q_INVOKABLE void setReferenceScope(const QString &scope);
    Q_INVOKABLE void setReferenceSearch(const QString &query);
    Q_INVOKABLE void toggleReferenceChoice(const QString &id, bool selected);
    Q_INVOKABLE void selectAllVisibleReferences();
    Q_INVOKABLE void clearReferenceChoices();
    Q_INVOKABLE void previewReferenceChoice(const QString &id);
    Q_INVOKABLE void setReferenceBodyMode(const QString &mode);
    void setRailVisible(bool value); void setAiVisible(bool value); void setOutlineDrawerState(OutlineDrawerState value);
signals:
    void moduleChanged(); void projectChanged(); void selectedChapterChanged(); void selectedCharacterChanged();
    void totalWordsChanged(); void chapterWordsChanged();
    void versionsChanged();
    void versionFilterChanged();
    void versionComparisonChanged();
    void formRequested(const QString &kind, const QString &context);
    void formCompleted(const QString &kind, const QString &createdId);
    void confirmRequested(const QString &kind, const QString &id);
    void readerRequested(const QString &chapterId);
    void loreRemoved(const QString &id);
    void volumeRemoved(const QString &id, const QString &replacementId);
    void volumesChanged(); void loreCategoriesChanged(); void readerChapterChanged();
    void chapterVolumeFilterChanged();
    void outlineRevealReady(int row);
    void chapterMoveAvailabilityChanged();
    void chapterStatsChanged();
    void selectedRelationsChanged();
    void candidateChanged(); void railVisibleChanged(); void aiVisibleChanged(); void outlineDrawerStateChanged();
    void toastRequested(const QString &message);
    void castDialogRequested(); void castDialogChanged();
    void referenceDialogRequested(); void referenceDialogChanged(); void aiContextChanged();
    void storyRevisionChanged();
    void ideasChanged();
    void sourceRequested(const QString &chapterId, const QString &eventId);
private:
    // Move history records identity and placement only; content stays live.
    using ChapterOrderSnapshot = QVector<QPair<QString, QString>>;
    struct ProjectWorkspace {
        QVector<QVariantMap> chapters;
        QVector<QVariantMap> volumes;
        QVector<QVariantMap> characters;
        QVector<QVariantMap> npcs;
        QVector<QVariantMap> relations;
        QVector<QVariantMap> items;
        QVector<QVariantMap> lore;
        QHash<QString, QVector<QVariantMap>> versions;
        QString selectedChapterId;
        QString selectedCharacterId;
        int totalWords = 0;
        QHash<QString, int> chapterWordCounts;
        QSet<QString> collapsedVolumeIds;
        QVector<ChapterOrderSnapshot> chapterMoveHistory;
    };
    void seed(); void seedDemoWorkspace(); void refreshVersionModel(); void rebuildWordCounts(); void dispatchWordCount(); QVariantMap selectedChapter() const;
    void refreshVisibleVersions();
    void recordAutoVersion();
    void resetVersionComparison();
    void appendVersion(const QString &chapterId, const QString &label,
                       const QString &kind, const QString &body);
    void rebuildOutlineRows();
    void dispatchOutlineBuild();
    ChapterOrderSnapshot chapterOrderSnapshot() const;
    void renumberChapters(QVector<QVariantMap> &chapters) const;
    void syncVolumeChapterCounts();
    void rebuildSelectedRelations();
    int countChaptersWithStatus(const QString &status) const;
    void flushChapterBody();
    bool saveWorkspace(); void loadWorkspace(const QString &projectId);
    void loadIdeas(); void persistIdeas() const;
    void refreshProjectModel();
    int activeProjectCount() const;
    void createProjectWithDetails(const QString &title, const QString &genre);
    QString createVolumeWithTitle(const QString &title);
    void createChapterWithDetails(const QString &volumeId, const QString &title, const QString &summary);
    QString createLoreWithDetails(const QVariantMap &values);
    void createCharacterWithDetails(const QVariantMap &values);
    StoryTimeline::Data storyData() const;
    QVariantMap writingPoint(const QString &chapterId) const;
    void touchStory();
    void initializeCastIdsFromLegacy();
    void syncCastSummaries();
    void rebuildCastChoices();
    void rebuildReferenceChoices();
    QVariantMap currentAiContext() const;
    QVector<QVariantMap> buildReferenceItems(const QVariantMap &context) const;
    QString referenceText(const QVariantMap &reference, const QHash<QString, QString> &modes) const;
    int referenceTotal(const QVariantMap &context, const QVector<QVariantMap> &references,
                       const QSet<QString> &selected, const QHash<QString, QString> &modes) const;
    QString aiContextKey(const QVariantMap &context) const;
    struct ReferenceSession {
        QSet<QString> selected;
        QHash<QString, QString> modes;
        bool initialized = false;
    };
    QVariantMap m_project; QVector<QVariantMap> m_projectStore; Module m_module = ProjectModule;
    QHash<QString, ProjectWorkspace> m_workspaces;
    Store m_store;
    bool m_databaseMode = false;
    bool m_loadingWorkspace = false;
    QHash<QString, QVector<QVariantMap>> m_versionStore;
    QString m_selectedChapterId, m_selectedCharacterId, m_candidate; bool m_railVisible = true, m_aiVisible = false;
    OutlineDrawerState m_outlineDrawerState = DrawerClosed;
    QString m_readerChapterId;
    int m_totalWords = 0;
    QHash<QString, int> m_chapterWordCounts;
    QString m_pendingBodyChapterId;
    QString m_pendingBody;
    QString m_autoVersionChapterId;
    QHash<QString, quint64> m_countRevisions;
    QString m_chapterSearch;
    QString m_chapterVolumeFilter = QStringLiteral("所有卷");
    QSet<QString> m_collapsedVolumeIds;
    QVector<ChapterOrderSnapshot> m_chapterMoveHistory;
    QVector<QVariantMap> m_relations;
    QVector<QVariantMap> m_items;
    QVector<QVariantMap> m_ideas;
    QHash<QString, QString> m_writingPositionByChapter;
    int m_storyRevision = 0;
    mutable int m_characterProgressionCacheRevision = -1;
    mutable QHash<QString, QVariantMap> m_characterProgressionCache;
    QTimer m_wordCountTimer;
    QTimer m_outlineTimer;
    QTimer m_bodyCommitTimer;
    QTimer m_autoVersionTimer;
    bool m_importantVersionsOnly = false;
    QString m_comparisonLeftId;
    QString m_comparisonRightId;
    QString m_comparisonMessage = QStringLiteral("选择两个版本，逐段查看变化。");
    bool m_comparisonReady = false;
    bool m_comparisonBusy = false;
    quint64 m_comparisonRevision = 0;
    quint64 m_outlineRevision = 0;
    QString m_revealChapterId;
    MapListModel m_projects, m_chapters, m_characters, m_lore, m_versions, m_volumes;
    MapListModel m_npcs, m_castChoices, m_referenceChoices;
    MapListModel m_visibleVersions, m_versionDiffRows;
    MapListModel m_outlineRows;
    MapListModel m_selectedRelations;
    FilteredListModel m_filteredLore{FilteredListModel::Kind::Lore};
    FilteredListModel m_filteredCharacters{FilteredListModel::Kind::Character};
    bool m_castActive = false;
    QString m_castProjectId, m_castChapterId, m_castFilter = QStringLiteral("all"), m_castSearch;
    QString m_castPreviewId;
    QVector<QVariantMap> m_castProfilesDraft, m_castNpcsDraft;
    QVariantMap m_newNpcDraft;
    QSet<QString> m_castSelected;
    QHash<QString, QString> m_castPromotions;
    bool m_referenceActive = false;
    QString m_referenceProjectId, m_referenceContextKey, m_referenceFilter = QStringLiteral("all");
    bool m_referenceSelectedOnly = false;
    QString m_referenceScope = QStringLiteral("all"), m_referenceSearch, m_referencePreviewId;
    QVariantMap m_referenceContext;
    QVector<QVariantMap> m_referenceItems;
    QSet<QString> m_referenceSelected;
    QHash<QString, QString> m_referenceModes;
    QHash<QString, ReferenceSession> m_referenceSessions;
    SettingTab m_settingTab = SettingLore;
    QString m_settingLoreId;
    int m_outlineContextTier = 2;
    QString m_outlineContextVolumeId;
};

struct AppControllerQml
{
    Q_GADGET
    QML_FOREIGN(AppController)
    QML_NAMED_ELEMENT(AppController)
    QML_SINGLETON
public:
    static AppController *instance;
    static AppController *create(QQmlEngine *engine, QJSEngine *scriptEngine);
};
