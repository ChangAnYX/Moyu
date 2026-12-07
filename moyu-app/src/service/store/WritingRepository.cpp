#include "WritingRepository.h"
#include "conn/SqliteConnection.h"

#include <QDateTime>
#include <QSet>
#include <QSqlRecord>
#include <QUuid>

using moyu_generated::Chapter;
using moyu_generated::ChapterCast;
using moyu_generated::Scene;
using moyu_generated::SceneBeat;
using moyu_generated::SceneCast;
using moyu_generated::SceneInteraction;
using moyu_generated::SceneInteractionRelation;
using moyu_generated::ScenePovPersona;

namespace {
struct LinkState {
    QString member;
    qint64 sort_order{};
    bool archived{};
};

bool sameIds(const QVector<QString> &existing, const QStringList &ids)
{
    if (existing.size() != ids.size()) return false;
    QSet<QString> expected(existing.cbegin(), existing.cend());
    QSet<QString> actual(ids.cbegin(), ids.cend());
    return expected.size() == ids.size() && actual.size() == ids.size() && expected == actual;
}

bool membersInProject(SqliteConnection &db, const QString &table,
                      const QString &projectId, const QStringList &ids)
{
    for (const QString &id : ids) {
        auto query = db.query(QStringLiteral("SELECT project_id FROM %1 WHERE id=? LIMIT 1").arg(table),
                              {id});
        if (!query.next() || query.value(0).toString() != projectId) return false;
    }
    return true;
}

bool replaceLinks(SqliteConnection &db, const QString &table, const QString &ownerColumn,
                  const QString &ownerId, const QString &memberColumn,
                  const QStringList &memberIds, const QString &projectId,
                  const QString &chapterId = {}, bool ordered = true)
{
    QSet<QString> desired;
    for (const QString &id : memberIds) {
        if (id.isEmpty() || desired.contains(id)) return false;
        desired.insert(id);
    }
    auto query = db.query(QStringLiteral("SELECT * FROM %1 WHERE %2=?").arg(table, ownerColumn),
                          {ownerId});
    if (!query.isActive()) return false;
    QVector<LinkState> existing;
    while (query.next()) {
        const QSqlRecord row = query.record();
        existing.append({row.value(memberColumn).toString(),
                         ordered ? row.value(QStringLiteral("sort_order")).toLongLong() : 0,
                         row.value(QStringLiteral("is_archive")).toBool()});
    }
    if (query.lastError().isValid() || !db.begin()) return false;
    for (const LinkState &row : existing) {
        if (desired.contains(row.member)) continue;
        if (!db.execute(QStringLiteral("DELETE FROM %1 WHERE %2=? AND %3=?")
                            .arg(table, ownerColumn, memberColumn), {ownerId, row.member})) {
            db.rollback();
            return false;
        }
    }
    const qint64 now = QDateTime::currentMSecsSinceEpoch();
    for (int i = 0; i < memberIds.size(); ++i) {
        const QString member = memberIds.at(i);
        const LinkState *old = nullptr;
        for (const LinkState &row : existing)
            if (row.member == member) { old = &row; break; }
        if (old) {
            if (ordered && (old->sort_order != i || old->archived)) {
                if (!db.execute(QStringLiteral(
                        "UPDATE %1 SET sort_order=?,is_archive=0,archived_at_ms=NULL,"
                        "updated_at_ms=? WHERE %2=? AND %3=?").arg(table, ownerColumn, memberColumn),
                        {i, now, ownerId, member})) {
                    db.rollback();
                    return false;
                }
            } else if (old->archived) {
                if (!db.execute(QStringLiteral(
                        "UPDATE %1 SET is_archive=0,archived_at_ms=NULL,updated_at_ms=? "
                        "WHERE %2=? AND %3=?").arg(table, ownerColumn, memberColumn),
                        {now, ownerId, member})) {
                    db.rollback();
                    return false;
                }
            }
            continue;
        }
        bool inserted = false;
        if (ordered && !chapterId.isEmpty()) {
            inserted = db.execute(QStringLiteral(
                "INSERT INTO %1 (project_id,chapter_id,%2,%3,sort_order,created_at_ms,updated_at_ms)"
                " VALUES (?,?,?,?,?,?,?)").arg(table, ownerColumn, memberColumn),
                {projectId, chapterId, ownerId, member, i, now, now});
        } else if (ordered) {
            inserted = db.execute(QStringLiteral(
                "INSERT INTO %1 (project_id,%2,%3,sort_order,created_at_ms,updated_at_ms)"
                " VALUES (?,?,?,?,?,?)").arg(table, ownerColumn, memberColumn),
                {projectId, ownerId, member, i, now, now});
        } else {
            inserted = db.execute(QStringLiteral(
                "INSERT INTO %1 (project_id,%2,%3,created_at_ms,updated_at_ms)"
                " VALUES (?,?,?,?,?)").arg(table, ownerColumn, memberColumn),
                {projectId, ownerId, member, now, now});
        }
        if (!inserted) { db.rollback(); return false; }
    }
    if (!db.commit()) { db.rollback(); return false; }
    return true;
}
}

WritingRepository::WritingRepository() : m_connection(SqliteConnection::instance()) {}

std::optional<Chapter> WritingRepository::createChapter(const QString &volume_id,
                                                        const QString &title)
{
    if (title.trimmed().isEmpty()) return std::nullopt;
    auto parent = m_connection.query(QStringLiteral(
        "SELECT project_id FROM volumes WHERE id=? AND is_archive=0 LIMIT 1"), {volume_id});
    if (!parent.next()) return std::nullopt;
    const QString projectId = parent.value(0).toString();
    parent.finish();
    auto order = m_connection.query(QStringLiteral(
        "SELECT COALESCE(MAX(sort_order),-1)+1 FROM chapters WHERE volume_id=?"), {volume_id});
    if (!order.next()) return std::nullopt;
    const qint64 sortOrder = order.value(0).toLongLong();
    order.finish();
    const QString id = QUuid::createUuid().toString(QUuid::WithoutBraces);
    const qint64 now = QDateTime::currentMSecsSinceEpoch();
    if (!m_connection.execute(QStringLiteral(
        "INSERT INTO chapters (id,project_id,volume_id,title,sort_order,created_at_ms,updated_at_ms) "
        "VALUES (?,?,?,?,?,?,?)"), {id, projectId, volume_id, title.trimmed(), sortOrder, now, now}))
        return std::nullopt;
    return chapter(id);
}

std::optional<Scene> WritingRepository::createScene(const QString &chapter_id,
                                                     const QString &title)
{
    if (title.trimmed().isEmpty()) return std::nullopt;
    auto parent = m_connection.query(QStringLiteral(
        "SELECT c.project_id FROM chapters c JOIN volumes v ON v.id=c.volume_id "
        "AND v.project_id=c.project_id WHERE c.id=? AND c.is_archive=0 AND v.is_archive=0 LIMIT 1"),
        {chapter_id});
    if (!parent.next()) return std::nullopt;
    const QString projectId = parent.value(0).toString();
    parent.finish();
    auto order = m_connection.query(QStringLiteral(
        "SELECT COALESCE(MAX(sort_order),-1)+1 FROM scenes WHERE chapter_id=?"), {chapter_id});
    if (!order.next()) return std::nullopt;
    const qint64 sortOrder = order.value(0).toLongLong();
    order.finish();
    const QString id = QUuid::createUuid().toString(QUuid::WithoutBraces);
    const qint64 now = QDateTime::currentMSecsSinceEpoch();
    if (!m_connection.execute(QStringLiteral(
        "INSERT INTO scenes (id,project_id,chapter_id,title,sort_order,created_at_ms,updated_at_ms) "
        "VALUES (?,?,?,?,?,?,?)"), {id, projectId, chapter_id, title.trimmed(), sortOrder, now, now}))
        return std::nullopt;
    return scene(id);
}

std::optional<SceneBeat> WritingRepository::createBeat(const QString &scene_id,
                                                        const QString &text)
{
    auto parent = m_connection.query(QStringLiteral(
        "SELECT s.project_id,s.chapter_id FROM scenes s JOIN chapters c ON c.id=s.chapter_id "
        "AND c.project_id=s.project_id WHERE s.id=? AND s.is_archive=0 AND c.is_archive=0 LIMIT 1"),
        {scene_id});
    if (!parent.next()) return std::nullopt;
    const QString projectId = parent.value(0).toString();
    const QString chapterId = parent.value(1).toString();
    parent.finish();
    auto order = m_connection.query(QStringLiteral(
        "SELECT COALESCE(MAX(sort_order),-1)+1 FROM scene_beats WHERE scene_id=?"), {scene_id});
    if (!order.next()) return std::nullopt;
    const qint64 sortOrder = order.value(0).toLongLong();
    order.finish();
    const QString id = QUuid::createUuid().toString(QUuid::WithoutBraces);
    const qint64 now = QDateTime::currentMSecsSinceEpoch();
    if (!m_connection.execute(QStringLiteral(
        "INSERT INTO scene_beats (id,project_id,chapter_id,scene_id,text,sort_order,created_at_ms,updated_at_ms) "
        "VALUES (?,?,?,?,?,?,?,?)"),
        {id, projectId, chapterId, scene_id, text, sortOrder, now, now}))
        return std::nullopt;
    return beat(id);
}

std::optional<SceneInteraction> WritingRepository::createInteraction(const QString &scene_id,
                                                                      const QString &summary)
{
    auto parent = m_connection.query(QStringLiteral(
        "SELECT s.project_id,s.chapter_id FROM scenes s JOIN chapters c ON c.id=s.chapter_id "
        "AND c.project_id=s.project_id WHERE s.id=? AND s.is_archive=0 AND c.is_archive=0 LIMIT 1"),
        {scene_id});
    if (!parent.next()) return std::nullopt;
    const QString projectId = parent.value(0).toString();
    const QString chapterId = parent.value(1).toString();
    parent.finish();
    auto order = m_connection.query(QStringLiteral(
        "SELECT COALESCE(MAX(sort_order),-1)+1 FROM scene_interactions WHERE scene_id=?"), {scene_id});
    if (!order.next()) return std::nullopt;
    const qint64 sortOrder = order.value(0).toLongLong();
    order.finish();
    const QString id = QUuid::createUuid().toString(QUuid::WithoutBraces);
    const qint64 now = QDateTime::currentMSecsSinceEpoch();
    if (!m_connection.execute(QStringLiteral(
        "INSERT INTO scene_interactions "
        "(id,project_id,chapter_id,scene_id,summary,sort_order,created_at_ms,updated_at_ms) "
        "VALUES (?,?,?,?,?,?,?,?)"),
        {id, projectId, chapterId, scene_id, summary, sortOrder, now, now}))
        return std::nullopt;
    return interaction(id);
}

QVector<Chapter> WritingRepository::chapters(const QString &project_id, bool include_archived)
{
    auto query = m_connection.query(QStringLiteral(
        "SELECT * FROM chapters WHERE project_id=? %1 ORDER BY sort_order,created_at_ms,id")
        .arg(include_archived ? QString() : QStringLiteral("AND is_archive=0")), {project_id});
    return moyu_generated::mapping::mapAll(query, moyu_generated::mapping::chapterFromRecord);
}

std::optional<Chapter> WritingRepository::chapter(const QString &chapter_id)
{
    auto query = m_connection.query(QStringLiteral("SELECT * FROM chapters WHERE id=? LIMIT 1"),
                                    {chapter_id});
    const auto rows = moyu_generated::mapping::mapAll(query, moyu_generated::mapping::chapterFromRecord);
    if (rows.isEmpty()) return std::nullopt;
    return rows.first();
}




std::optional<Scene> WritingRepository::scene(const QString &scene_id)
{
    auto query = m_connection.query(QStringLiteral("SELECT * FROM scenes WHERE id=? LIMIT 1"),
                                    {scene_id});
    const auto rows = moyu_generated::mapping::mapAll(query, moyu_generated::mapping::sceneFromRecord);
    if (rows.isEmpty()) return std::nullopt;
    return rows.first();
}




std::optional<SceneBeat> WritingRepository::beat(const QString &beat_id)
{
    auto query = m_connection.query(QStringLiteral("SELECT * FROM scene_beats WHERE id=? LIMIT 1"),
                                    {beat_id});
    const auto rows = moyu_generated::mapping::mapAll(query, moyu_generated::mapping::sceneBeatFromRecord);
    if (rows.isEmpty()) return std::nullopt;
    return rows.first();
}




std::optional<SceneInteraction> WritingRepository::interaction(const QString &interaction_id)
{
    auto query = m_connection.query(QStringLiteral("SELECT * FROM scene_interactions WHERE id=? LIMIT 1"),
                                    {interaction_id});
    const auto rows = moyu_generated::mapping::mapAll(query, moyu_generated::mapping::sceneInteractionFromRecord);
    if (rows.isEmpty()) return std::nullopt;
    return rows.first();
}




QVector<ChapterCast> WritingRepository::chapterCast(const QString &chapter_id)
{
    auto query = m_connection.query(QStringLiteral(
        "SELECT * FROM chapter_cast WHERE chapter_id=? AND is_archive=0 ORDER BY sort_order"),
        {chapter_id});
    return moyu_generated::mapping::mapAll(query, moyu_generated::mapping::chapterCastFromRecord);
}

QVector<ChapterCast> WritingRepository::projectChapterCast(const QString &project_id)
{
    auto query = m_connection.query(QStringLiteral(
        "SELECT * FROM chapter_cast WHERE project_id=? AND is_archive=0 ORDER BY sort_order"),
        {project_id});
    return moyu_generated::mapping::mapAll(query, moyu_generated::mapping::chapterCastFromRecord);
}

QVector<SceneCast> WritingRepository::sceneCast(const QString &scene_id)
{
    auto query = m_connection.query(QStringLiteral(
        "SELECT * FROM scene_cast WHERE scene_id=? AND is_archive=0 ORDER BY sort_order"), {scene_id});
    return moyu_generated::mapping::mapAll(query, moyu_generated::mapping::sceneCastFromRecord);
}

QVector<SceneCast> WritingRepository::projectSceneCast(const QString &project_id)
{
    auto query = m_connection.query(QStringLiteral(
        "SELECT * FROM scene_cast WHERE project_id=? AND is_archive=0 ORDER BY sort_order"),
        {project_id});
    return moyu_generated::mapping::mapAll(query, moyu_generated::mapping::sceneCastFromRecord);
}

QVector<ScenePovPersona> WritingRepository::scenePovPersonas(const QString &scene_id)
{
    auto query = m_connection.query(QStringLiteral(
        "SELECT * FROM scene_pov_personas WHERE scene_id=? AND is_archive=0 ORDER BY sort_order"),
        {scene_id});
    return moyu_generated::mapping::mapAll(query, moyu_generated::mapping::scenePovPersonaFromRecord);
}

QVector<SceneInteractionRelation> WritingRepository::interactionRelations(const QString &interaction_id)
{
    auto query = m_connection.query(QStringLiteral(
        "SELECT * FROM scene_interaction_relations WHERE interaction_id=? "
        "AND is_archive=0 ORDER BY created_at_ms"), {interaction_id});
    return moyu_generated::mapping::mapAll(
        query, moyu_generated::mapping::sceneInteractionRelationFromRecord);
}

QVector<SceneInteractionRelation> WritingRepository::projectInteractionRelations(const QString &project_id)
{
    auto query = m_connection.query(QStringLiteral(
        "SELECT * FROM scene_interaction_relations WHERE project_id=? AND is_archive=0 "
        "ORDER BY created_at_ms"), {project_id});
    return moyu_generated::mapping::mapAll(
        query, moyu_generated::mapping::sceneInteractionRelationFromRecord);
}

bool WritingRepository::setChapterCast(const QString &chapter_id, const QStringList &persona_ids)
{
    const auto parent = chapter(chapter_id);
    if (!parent || !membersInProject(m_connection, QStringLiteral("personas"),
                                      parent->project_id, persona_ids)) return false;
    return replaceLinks(m_connection, QStringLiteral("chapter_cast"), QStringLiteral("chapter_id"),
                        chapter_id, QStringLiteral("persona_id"), persona_ids, parent->project_id);
}

bool WritingRepository::setSceneCast(const QString &scene_id, const QStringList &persona_ids)
{
    const auto parent = scene(scene_id);
    if (!parent || !membersInProject(m_connection, QStringLiteral("personas"),
                                      parent->project_id, persona_ids)) return false;
    return replaceLinks(m_connection, QStringLiteral("scene_cast"), QStringLiteral("scene_id"),
                        scene_id, QStringLiteral("persona_id"), persona_ids,
                        parent->project_id, parent->chapter_id);
}

bool WritingRepository::setScenePovPersonas(const QString &scene_id, const QStringList &persona_ids)
{
    const auto parent = scene(scene_id);
    if (!parent || !membersInProject(m_connection, QStringLiteral("personas"),
                                      parent->project_id, persona_ids)) return false;
    const QSet<QString> desired(persona_ids.cbegin(), persona_ids.cend());
    auto referenced = m_connection.query(QStringLiteral(
        "SELECT pov_persona_id FROM scene_beats WHERE scene_id=? AND pov_persona_id IS NOT NULL"),
        {scene_id});
    if (!referenced.isActive()) return false;
    while (referenced.next())
        if (!desired.contains(referenced.value(0).toString())) return false;
    if (referenced.lastError().isValid()) return false;
    return replaceLinks(m_connection, QStringLiteral("scene_pov_personas"),
                        QStringLiteral("scene_id"), scene_id, QStringLiteral("persona_id"),
                        persona_ids, parent->project_id, parent->chapter_id);
}

bool WritingRepository::setInteractionRelations(
    const QString &interaction_id, const QStringList &relation_ids)
{
    const auto parent = interaction(interaction_id);
    if (!parent || !membersInProject(m_connection, QStringLiteral("story_relations"),
                                      parent->project_id, relation_ids)) return false;
    return replaceLinks(m_connection, QStringLiteral("scene_interaction_relations"),
                        QStringLiteral("interaction_id"), interaction_id,
                        QStringLiteral("relation_id"), relation_ids, parent->project_id, {}, false);
}

bool WritingRepository::moveChapter(
    const QString &chapter_id, const QString &volume_id, int sort_order)
{
    const auto current = chapter(chapter_id);
    auto target = m_connection.query(QStringLiteral("SELECT project_id FROM volumes WHERE id=? LIMIT 1"),
                                     {volume_id});
    if (!current || !target.next() || sort_order < 0
        || current->project_id != target.value(0).toString()) return false;
    return m_connection.execute(QStringLiteral(
        "UPDATE chapters SET volume_id=?,sort_order=?,updated_at_ms=? WHERE id=?"),
        {volume_id, sort_order, QDateTime::currentMSecsSinceEpoch(), chapter_id});
}

bool WritingRepository::reorderChapters(const QString &volume_id, const QStringList &chapter_ids)
{
    auto query = m_connection.query(QStringLiteral("SELECT id FROM chapters WHERE volume_id=?"),
                                    {volume_id});
    if (!query.isActive()) return false;
    QVector<QString> existing;
    while (query.next()) existing.append(query.value(0).toString());
    if (query.lastError().isValid() || !sameIds(existing, chapter_ids)
        || !m_connection.begin()) return false;
    for (int i = 0; i < chapter_ids.size(); ++i) {
        if (!m_connection.execute(QStringLiteral(
                "UPDATE chapters SET sort_order=?,updated_at_ms=? WHERE id=?"),
                {i, QDateTime::currentMSecsSinceEpoch(), chapter_ids.at(i)})) {
            m_connection.rollback();
            return false;
        }
    }
    if (!m_connection.commit()) { m_connection.rollback(); return false; }
    return true;
}

bool WritingRepository::applyChapterOrder(
    const QString &project_id, const QVector<QPair<QString, QString>> &chapter_volume_order)
{
    const auto existing = chapters(project_id);
    if (existing.size() != chapter_volume_order.size()) return false;
    QSet<QString> expected;
    for (const Chapter &row : existing) expected.insert(row.id);
    QSet<QString> seen;
    for (const auto &entry : chapter_volume_order) {
        auto volume = m_connection.query(
            QStringLiteral("SELECT project_id FROM volumes WHERE id=? LIMIT 1"), {entry.second});
        if (!expected.contains(entry.first) || seen.contains(entry.first)
            || !volume.next() || volume.value(0).toString() != project_id) return false;
        seen.insert(entry.first);
    }
    if (!m_connection.begin()) return false;
    for (int i = 0; i < chapter_volume_order.size(); ++i) {
        const auto &entry = chapter_volume_order.at(i);
        if (!m_connection.execute(QStringLiteral(
                "UPDATE chapters SET volume_id=?,sort_order=?,updated_at_ms=? WHERE id=?"),
                {entry.second, i, QDateTime::currentMSecsSinceEpoch(), entry.first})) {
            m_connection.rollback();
            return false;
        }
    }
    if (!m_connection.commit()) { m_connection.rollback(); return false; }
    return true;
}

bool WritingRepository::reorderScenes(const QString &chapter_id, const QStringList &scene_ids)
{
    auto query = m_connection.query(QStringLiteral("SELECT id FROM scenes WHERE chapter_id=?"),
                                    {chapter_id});
    if (!query.isActive()) return false;
    QVector<QString> existing;
    while (query.next()) existing.append(query.value(0).toString());
    if (query.lastError().isValid() || !sameIds(existing, scene_ids)
        || !m_connection.begin()) return false;
    for (int i = 0; i < scene_ids.size(); ++i) {
        if (!m_connection.execute(QStringLiteral(
                "UPDATE scenes SET sort_order=?,updated_at_ms=? WHERE id=?"),
                {i, QDateTime::currentMSecsSinceEpoch(), scene_ids.at(i)})) {
            m_connection.rollback();
            return false;
        }
    }
    if (!m_connection.commit()) { m_connection.rollback(); return false; }
    return true;
}

bool WritingRepository::reorderBeats(const QString &scene_id, const QStringList &beat_ids)
{
    auto query = m_connection.query(QStringLiteral("SELECT id FROM scene_beats WHERE scene_id=?"),
                                    {scene_id});
    if (!query.isActive()) return false;
    QVector<QString> existing;
    while (query.next()) existing.append(query.value(0).toString());
    if (query.lastError().isValid() || !sameIds(existing, beat_ids)
        || !m_connection.begin()) return false;
    for (int i = 0; i < beat_ids.size(); ++i) {
        if (!m_connection.execute(QStringLiteral(
                "UPDATE scene_beats SET sort_order=?,updated_at_ms=? WHERE id=?"),
                {i, QDateTime::currentMSecsSinceEpoch(), beat_ids.at(i)})) {
            m_connection.rollback();
            return false;
        }
    }
    if (!m_connection.commit()) { m_connection.rollback(); return false; }
    return true;
}

bool WritingRepository::deleteInteraction(const QString &interaction_id)
{
    if (!interaction(interaction_id) || !m_connection.begin()) return false;
    if (!m_connection.execute(QStringLiteral(
            "DELETE FROM scene_interaction_relations WHERE interaction_id=?"), {interaction_id})
        || !m_connection.execute(QStringLiteral(
            "DELETE FROM scene_interactions WHERE id=?"), {interaction_id})) {
        m_connection.rollback();
        return false;
    }
    if (!m_connection.commit()) { m_connection.rollback(); return false; }
    return true;
}

bool WritingRepository::deleteBeat(const QString &beat_id)
{
    if (!beat(beat_id) || !m_connection.begin()) return false;
    const QStringList sql{
        QStringLiteral("DELETE FROM event_effects WHERE event_id IN (SELECT id FROM story_events WHERE beat_id=?)"),
        QStringLiteral("DELETE FROM story_events WHERE beat_id=?"),
        QStringLiteral("DELETE FROM change_proposals WHERE beat_id=?"),
        QStringLiteral("DELETE FROM scene_beats WHERE id=?")};
    for (const QString &statement : sql)
        if (!m_connection.execute(statement, {beat_id})) { m_connection.rollback(); return false; }
    if (!m_connection.commit()) { m_connection.rollback(); return false; }
    return true;
}

bool WritingRepository::deleteScene(const QString &scene_id)
{
    if (!scene(scene_id) || !m_connection.begin()) return false;
    const QStringList sql{
        QStringLiteral("DELETE FROM event_effects WHERE event_id IN (SELECT id FROM story_events WHERE scene_id=?)"),
        QStringLiteral("DELETE FROM story_events WHERE scene_id=?"),
        QStringLiteral("DELETE FROM change_proposals WHERE scene_id=?"),
        QStringLiteral("DELETE FROM scene_interaction_relations WHERE interaction_id IN (SELECT id FROM scene_interactions WHERE scene_id=?)"),
        QStringLiteral("DELETE FROM scene_interactions WHERE scene_id=?"),
        QStringLiteral("DELETE FROM scene_beats WHERE scene_id=?"),
        QStringLiteral("DELETE FROM scene_pov_personas WHERE scene_id=?"),
        QStringLiteral("DELETE FROM scene_cast WHERE scene_id=?"),
        QStringLiteral("DELETE FROM scenes WHERE id=?")};
    for (const QString &statement : sql)
        if (!m_connection.execute(statement, {scene_id})) { m_connection.rollback(); return false; }
    if (!m_connection.commit()) { m_connection.rollback(); return false; }
    return true;
}

bool WritingRepository::deleteChapter(const QString &chapter_id)
{
    if (!chapter(chapter_id) || !m_connection.begin()) return false;
    const QStringList sql{
        QStringLiteral("DELETE FROM event_effects WHERE event_id IN (SELECT id FROM story_events WHERE chapter_id=?)"),
        QStringLiteral("DELETE FROM story_events WHERE chapter_id=?"),
        QStringLiteral("DELETE FROM change_proposals WHERE chapter_id=?"),
        QStringLiteral("DELETE FROM chapter_versions WHERE chapter_id=?"),
        QStringLiteral("DELETE FROM scene_interaction_relations WHERE interaction_id IN (SELECT id FROM scene_interactions WHERE chapter_id=?)"),
        QStringLiteral("DELETE FROM scene_interactions WHERE chapter_id=?"),
        QStringLiteral("DELETE FROM scene_beats WHERE chapter_id=?"),
        QStringLiteral("DELETE FROM scene_pov_personas WHERE chapter_id=?"),
        QStringLiteral("DELETE FROM scene_cast WHERE chapter_id=?"),
        QStringLiteral("DELETE FROM scenes WHERE chapter_id=?"),
        QStringLiteral("DELETE FROM chapter_cast WHERE chapter_id=?"),
        QStringLiteral("DELETE FROM chapters WHERE id=?")};
    for (const QString &statement : sql)
        if (!m_connection.execute(statement, {chapter_id})) { m_connection.rollback(); return false; }
    if (!m_connection.commit()) { m_connection.rollback(); return false; }
    return true;
}
