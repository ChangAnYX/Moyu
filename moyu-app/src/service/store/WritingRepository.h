#pragma once

#include <QVariantMap>
#include <QPair>
#include <QVector>

class SqliteConnection;
class Store;

class WritingRepository final
{
public:
    QVector<QVariantMap> chapters(const QString &project_id, bool include_archived = false);
    QVariantMap chapter(const QString &chapter_id);
    QString createChapter(const QString &volume_id, const QVariantMap &fields);
    bool updateChapter(const QString &chapter_id, const QVariantMap &changes);
    bool setChapterArchived(const QString &chapter_id, bool archived);
    bool deleteChapter(const QString &chapter_id);

    QVector<QVariantMap> scenes(const QString &chapter_id, bool include_archived = false);
    QVariantMap scene(const QString &scene_id);
    QString createScene(const QString &chapter_id, const QVariantMap &fields);
    bool updateScene(const QString &scene_id, const QVariantMap &changes);
    bool setSceneArchived(const QString &scene_id, bool archived);
    bool deleteScene(const QString &scene_id);

    QVector<QVariantMap> beats(const QString &scene_id, bool include_archived = false);
    QVariantMap beat(const QString &beat_id);
    QString createBeat(const QString &scene_id, const QVariantMap &fields);
    bool updateBeat(const QString &beat_id, const QVariantMap &changes);
    bool setBeatArchived(const QString &beat_id, bool archived);
    bool deleteBeat(const QString &beat_id);

    QVector<QVariantMap> interactions(const QString &scene_id, bool include_archived = false);
    QVariantMap interaction(const QString &interaction_id);
    QString createInteraction(const QString &scene_id, const QVariantMap &fields = {});
    bool updateInteraction(const QString &interaction_id, const QVariantMap &changes);
    bool setInteractionArchived(const QString &interaction_id, bool archived);
    bool deleteInteraction(const QString &interaction_id);

    QVector<QVariantMap> chapterCast(const QString &chapter_id);
    QVector<QVariantMap> sceneCast(const QString &scene_id);
    QVector<QVariantMap> scenePovPersonas(const QString &scene_id);
    QVector<QVariantMap> interactionRelations(const QString &interaction_id);

    // 在单个事务内移动章节到目标卷并调整顺序，拒绝跨项目移动。
    bool moveChapter(const QString &chapter_id, const QString &volume_id, int sort_order);
    // 按完整 ID 列表重排卷内章节；列表不完整或含跨卷 ID 时不写入。
    bool reorderChapters(const QString &volume_id, const QStringList &chapter_ids);
    // 原子应用项目内章节的卷归属与全书顺序，用于拖拽和撤销。
    bool applyChapterOrder(const QString &project_id,
                           const QVector<QPair<QString, QString>> &chapter_volume_order);
    // 按完整 ID 列表重排章节内场景；列表不完整或含跨章 ID 时不写入。
    bool reorderScenes(const QString &chapter_id, const QStringList &scene_ids);
    // 按完整 ID 列表重排场景内节拍；列表不完整或含跨场景 ID 时不写入。
    bool reorderBeats(const QString &scene_id, const QStringList &beat_ids);
    // 原子替换章节登场名单，保持未变化关联的创建时间。
    bool setChapterCast(const QString &chapter_id, const QStringList &persona_ids);
    // 原子替换场景登场名单，成员必须属于同一项目。
    bool setSceneCast(const QString &scene_id, const QStringList &persona_ids);
    // 原子替换场景视角人物；已被节拍引用的关联不能被移除。
    bool setScenePovPersonas(const QString &scene_id, const QStringList &persona_ids);
    // 原子替换互动引用的关系类型，成员必须属于同一项目。
    bool setInteractionRelations(const QString &interaction_id, const QStringList &relation_ids);

private:
    friend class Store;
    explicit WritingRepository(SqliteConnection &connection);
    SqliteConnection &m_connection;
};
