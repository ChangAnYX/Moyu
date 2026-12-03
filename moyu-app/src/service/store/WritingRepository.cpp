#include "WritingRepository.h"
#include "conn/SqliteConnection.h"

#include <QDateTime>
#include <QSet>

namespace {
const QStringList chapterFields{QStringLiteral("title"), QStringLiteral("summary"),
    QStringLiteral("body"), QStringLiteral("target_word_count"), QStringLiteral("beats_text"),
    QStringLiteral("emotion"), QStringLiteral("dialogue"), QStringLiteral("focus"),
    QStringLiteral("status_code"), QStringLiteral("sort_order")};
const QStringList sceneFields{QStringLiteral("title"), QStringLiteral("summary"),
    QStringLiteral("goal"), QStringLiteral("conflict"), QStringLiteral("outcome"),
    QStringLiteral("author_notes"), QStringLiteral("emotion"), QStringLiteral("dialogue"),
    QStringLiteral("focus"), QStringLiteral("sort_order")};
const QStringList beatFields{QStringLiteral("text"), QStringLiteral("pov_persona_id"),
                             QStringLiteral("sort_order")};
const QStringList interactionFields{QStringLiteral("summary"), QStringLiteral("sort_order")};

bool sameIds(const QVector<QVariantMap> &rows, const QStringList &ids)
{
    if (rows.size() != ids.size()) return false;
    QSet<QString> expected;
    for (const auto &row : rows) expected.insert(row.value(QStringLiteral("id")).toString());
    QSet<QString> actual(ids.cbegin(), ids.cend());
    return expected.size() == ids.size() && actual.size() == ids.size() && expected == actual;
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
    const auto rows = db.query(QStringLiteral("SELECT * FROM %1 WHERE %2=?")
                                   .arg(table, ownerColumn), {ownerId});
    if (!db.begin()) return false;
    for (const auto &row : rows) {
        const QString member = row.value(memberColumn).toString();
        if (desired.contains(member)) continue;
        if (!db.execute(QStringLiteral("DELETE FROM %1 WHERE %2=? AND %3=?")
                            .arg(table, ownerColumn, memberColumn), {ownerId, member})) {
            db.rollback(); return false;
        }
    }
    const qint64 now = QDateTime::currentMSecsSinceEpoch();
    for (int i = 0; i < memberIds.size(); ++i) {
        const QString member = memberIds.at(i);
        QVariantMap old;
        for (const auto &row : rows) {
            if (row.value(memberColumn).toString() == member) { old = row; break; }
        }
        if (!old.isEmpty()) {
            if (ordered && old.value(QStringLiteral("sort_order")).toInt() != i
                && !db.execute(QStringLiteral("UPDATE %1 SET sort_order=?, updated_at_ms=? "
                                              "WHERE %2=? AND %3=?")
                                   .arg(table, ownerColumn, memberColumn),
                               {i, now, ownerId, member})) { db.rollback(); return false; }
            continue;
        }
        QVariantMap fields{{QStringLiteral("project_id"), projectId},
                           {ownerColumn, ownerId}, {memberColumn, member},
                           {QStringLiteral("created_at_ms"), now},
                           {QStringLiteral("updated_at_ms"), now}};
        if (!chapterId.isEmpty()) fields.insert(QStringLiteral("chapter_id"), chapterId);
        if (ordered) fields.insert(QStringLiteral("sort_order"), i);
        const QStringList columns = fields.keys();
        QStringList marks;
        QVariantList bindings;
        for (const QString &column : columns) { marks.append(QStringLiteral("?")); bindings.append(fields.value(column)); }
        if (!db.execute(QStringLiteral("INSERT INTO %1 (%2) VALUES (%3)")
                            .arg(table, columns.join(','), marks.join(',')), bindings)) {
            db.rollback(); return false;
        }
    }
    if (!db.commit()) { db.rollback(); return false; }
    return true;
}

bool membersInProject(SqliteConnection &db, const QString &table, const QString &projectId,
                      const QStringList &ids)
{
    for (const QString &id : ids) {
        const QVariantMap row = db.one(table, id);
        if (row.isEmpty() || row.value(QStringLiteral("project_id")).toString() != projectId)
            return false;
    }
    return true;
}
}

WritingRepository::WritingRepository(SqliteConnection &connection) : m_connection(connection) {}

QVector<QVariantMap> WritingRepository::chapters(const QString &project_id, bool include_archived)
{
    return m_connection.query(QStringLiteral("SELECT * FROM chapters WHERE project_id=? %1 "
                                             "ORDER BY sort_order, created_at_ms, id")
                                  .arg(include_archived ? QString() : QStringLiteral("AND is_archive=0")),
                              {project_id});
}
QVariantMap WritingRepository::chapter(const QString &chapter_id)
{ return m_connection.one(QStringLiteral("chapters"), chapter_id); }

QString WritingRepository::createChapter(const QString &volume_id, const QVariantMap &fields)
{
    const auto volume = m_connection.one(QStringLiteral("volumes"), volume_id);
    if (volume.isEmpty()) return {};
    QVariantMap row = fields;
    row.insert(QStringLiteral("volume_id"), volume_id);
    row.insert(QStringLiteral("project_id"), volume.value(QStringLiteral("project_id")));
    QStringList allowed = chapterFields;
    allowed << QStringLiteral("volume_id") << QStringLiteral("project_id");
    return m_connection.create(QStringLiteral("chapters"), row, allowed,
                               {QStringLiteral("project_id"), QStringLiteral("volume_id"),
                                QStringLiteral("title")});
}
bool WritingRepository::updateChapter(const QString &chapter_id, const QVariantMap &changes)
{ return m_connection.update(QStringLiteral("chapters"), chapter_id, changes, chapterFields); }
bool WritingRepository::setChapterArchived(const QString &chapter_id, bool archived)
{ return m_connection.setArchived(QStringLiteral("chapters"), chapter_id, archived); }

QVector<QVariantMap> WritingRepository::scenes(const QString &chapter_id, bool include_archived)
{
    return m_connection.query(QStringLiteral("SELECT * FROM scenes WHERE chapter_id=? %1 "
                                             "ORDER BY sort_order, created_at_ms, id")
                                  .arg(include_archived ? QString() : QStringLiteral("AND is_archive=0")),
                              {chapter_id});
}
QVariantMap WritingRepository::scene(const QString &scene_id)
{ return m_connection.one(QStringLiteral("scenes"), scene_id); }
QString WritingRepository::createScene(const QString &chapter_id, const QVariantMap &fields)
{
    const auto parent = chapter(chapter_id);
    if (parent.isEmpty()) return {};
    QVariantMap row = fields;
    row.insert(QStringLiteral("chapter_id"), chapter_id);
    row.insert(QStringLiteral("project_id"), parent.value(QStringLiteral("project_id")));
    QStringList allowed = sceneFields;
    allowed << QStringLiteral("chapter_id") << QStringLiteral("project_id");
    return m_connection.create(QStringLiteral("scenes"), row, allowed,
                               {QStringLiteral("project_id"), QStringLiteral("chapter_id"),
                                QStringLiteral("title")});
}
bool WritingRepository::updateScene(const QString &scene_id, const QVariantMap &changes)
{ return m_connection.update(QStringLiteral("scenes"), scene_id, changes, sceneFields); }
bool WritingRepository::setSceneArchived(const QString &scene_id, bool archived)
{ return m_connection.setArchived(QStringLiteral("scenes"), scene_id, archived); }

QVector<QVariantMap> WritingRepository::beats(const QString &scene_id, bool include_archived)
{
    return m_connection.query(QStringLiteral("SELECT * FROM scene_beats WHERE scene_id=? %1 "
                                             "ORDER BY sort_order, created_at_ms, id")
                                  .arg(include_archived ? QString() : QStringLiteral("AND is_archive=0")),
                              {scene_id});
}
QVariantMap WritingRepository::beat(const QString &beat_id)
{ return m_connection.one(QStringLiteral("scene_beats"), beat_id); }
QString WritingRepository::createBeat(const QString &scene_id, const QVariantMap &fields)
{
    const auto parent = scene(scene_id);
    if (parent.isEmpty()) return {};
    QVariantMap row = fields;
    row.insert(QStringLiteral("scene_id"), scene_id);
    row.insert(QStringLiteral("chapter_id"), parent.value(QStringLiteral("chapter_id")));
    row.insert(QStringLiteral("project_id"), parent.value(QStringLiteral("project_id")));
    QStringList allowed = beatFields;
    allowed << QStringLiteral("scene_id") << QStringLiteral("chapter_id")
            << QStringLiteral("project_id");
    return m_connection.create(QStringLiteral("scene_beats"), row, allowed,
                               {QStringLiteral("scene_id"), QStringLiteral("chapter_id"),
                                QStringLiteral("project_id")});
}
bool WritingRepository::updateBeat(const QString &beat_id, const QVariantMap &changes)
{ return m_connection.update(QStringLiteral("scene_beats"), beat_id, changes, beatFields); }
bool WritingRepository::setBeatArchived(const QString &beat_id, bool archived)
{ return m_connection.setArchived(QStringLiteral("scene_beats"), beat_id, archived); }

QVector<QVariantMap> WritingRepository::interactions(const QString &scene_id, bool include_archived)
{
    return m_connection.query(QStringLiteral("SELECT * FROM scene_interactions WHERE scene_id=? %1 "
                                             "ORDER BY sort_order, created_at_ms, id")
                                  .arg(include_archived ? QString() : QStringLiteral("AND is_archive=0")),
                              {scene_id});
}
QVariantMap WritingRepository::interaction(const QString &interaction_id)
{ return m_connection.one(QStringLiteral("scene_interactions"), interaction_id); }
QString WritingRepository::createInteraction(const QString &scene_id, const QVariantMap &fields)
{
    const auto parent = scene(scene_id);
    if (parent.isEmpty()) return {};
    QVariantMap row = fields;
    row.insert(QStringLiteral("scene_id"), scene_id);
    row.insert(QStringLiteral("chapter_id"), parent.value(QStringLiteral("chapter_id")));
    row.insert(QStringLiteral("project_id"), parent.value(QStringLiteral("project_id")));
    QStringList allowed = interactionFields;
    allowed << QStringLiteral("scene_id") << QStringLiteral("chapter_id")
            << QStringLiteral("project_id");
    return m_connection.create(QStringLiteral("scene_interactions"), row, allowed,
                               {QStringLiteral("scene_id"), QStringLiteral("chapter_id"),
                                QStringLiteral("project_id")});
}
bool WritingRepository::updateInteraction(const QString &interaction_id, const QVariantMap &changes)
{ return m_connection.update(QStringLiteral("scene_interactions"), interaction_id, changes, interactionFields); }
bool WritingRepository::setInteractionArchived(const QString &interaction_id, bool archived)
{ return m_connection.setArchived(QStringLiteral("scene_interactions"), interaction_id, archived); }

QVector<QVariantMap> WritingRepository::chapterCast(const QString &chapter_id)
{ return m_connection.query(QStringLiteral("SELECT * FROM chapter_cast WHERE chapter_id=? AND is_archive=0 ORDER BY sort_order"), {chapter_id}); }
QVector<QVariantMap> WritingRepository::sceneCast(const QString &scene_id)
{ return m_connection.query(QStringLiteral("SELECT * FROM scene_cast WHERE scene_id=? AND is_archive=0 ORDER BY sort_order"), {scene_id}); }
QVector<QVariantMap> WritingRepository::scenePovPersonas(const QString &scene_id)
{ return m_connection.query(QStringLiteral("SELECT * FROM scene_pov_personas WHERE scene_id=? AND is_archive=0 ORDER BY sort_order"), {scene_id}); }
QVector<QVariantMap> WritingRepository::interactionRelations(const QString &interaction_id)
{ return m_connection.query(QStringLiteral("SELECT * FROM scene_interaction_relations WHERE interaction_id=? AND is_archive=0 ORDER BY created_at_ms"), {interaction_id}); }

bool WritingRepository::setChapterCast(const QString &chapter_id, const QStringList &persona_ids)
{
    const auto parent = chapter(chapter_id);
    const QString projectId = parent.value(QStringLiteral("project_id")).toString();
    if (projectId.isEmpty() || !membersInProject(m_connection, QStringLiteral("personas"), projectId, persona_ids)) return false;
    return replaceLinks(m_connection, QStringLiteral("chapter_cast"), QStringLiteral("chapter_id"),
                        chapter_id, QStringLiteral("persona_id"), persona_ids, projectId);
}
bool WritingRepository::setSceneCast(const QString &scene_id, const QStringList &persona_ids)
{
    const auto parent = scene(scene_id);
    const QString projectId = parent.value(QStringLiteral("project_id")).toString();
    if (projectId.isEmpty() || !membersInProject(m_connection, QStringLiteral("personas"), projectId, persona_ids)) return false;
    return replaceLinks(m_connection, QStringLiteral("scene_cast"), QStringLiteral("scene_id"),
                        scene_id, QStringLiteral("persona_id"), persona_ids, projectId,
                        parent.value(QStringLiteral("chapter_id")).toString());
}
bool WritingRepository::setScenePovPersonas(const QString &scene_id, const QStringList &persona_ids)
{
    const auto parent = scene(scene_id);
    const QString projectId = parent.value(QStringLiteral("project_id")).toString();
    if (projectId.isEmpty() || !membersInProject(m_connection, QStringLiteral("personas"), projectId, persona_ids)) return false;
    return replaceLinks(m_connection, QStringLiteral("scene_pov_personas"), QStringLiteral("scene_id"),
                        scene_id, QStringLiteral("persona_id"), persona_ids, projectId,
                        parent.value(QStringLiteral("chapter_id")).toString());
}
bool WritingRepository::setInteractionRelations(const QString &interaction_id, const QStringList &relation_ids)
{
    const auto parent = interaction(interaction_id);
    const QString projectId = parent.value(QStringLiteral("project_id")).toString();
    if (projectId.isEmpty() || !membersInProject(m_connection, QStringLiteral("story_relations"), projectId, relation_ids)) return false;
    return replaceLinks(m_connection, QStringLiteral("scene_interaction_relations"),
                        QStringLiteral("interaction_id"), interaction_id,
                        QStringLiteral("relation_id"), relation_ids, projectId, {}, false);
}

bool WritingRepository::moveChapter(const QString &chapter_id, const QString &volume_id, int sort_order)
{
    const auto current = chapter(chapter_id);
    const auto target = m_connection.one(QStringLiteral("volumes"), volume_id);
    if (current.isEmpty() || target.isEmpty() || sort_order < 0
        || current.value(QStringLiteral("project_id")) != target.value(QStringLiteral("project_id"))) return false;
    return m_connection.execute(QStringLiteral("UPDATE chapters SET volume_id=?, sort_order=?, updated_at_ms=? WHERE id=?"),
                                {volume_id, sort_order, QDateTime::currentMSecsSinceEpoch(), chapter_id});
}

bool WritingRepository::reorderChapters(const QString &volume_id, const QStringList &chapter_ids)
{
    const auto rows = m_connection.query(QStringLiteral("SELECT id FROM chapters WHERE volume_id=?"), {volume_id});
    if (!sameIds(rows, chapter_ids) || !m_connection.begin()) return false;
    for (int i = 0; i < chapter_ids.size(); ++i)
        if (!updateChapter(chapter_ids.at(i), {{QStringLiteral("sort_order"), i}})) {
            m_connection.rollback(); return false;
        }
    if (!m_connection.commit()) { m_connection.rollback(); return false; }
    return true;
}
bool WritingRepository::applyChapterOrder(const QString &project_id,
    const QVector<QPair<QString, QString>> &chapter_volume_order)
{
    const auto existing = chapters(project_id);
    if (existing.size() != chapter_volume_order.size()) return false;
    QSet<QString> expected;
    for (const auto &row : existing) expected.insert(row.value(QStringLiteral("id")).toString());
    QSet<QString> seen;
    for (const auto &entry : chapter_volume_order) {
        if (!expected.contains(entry.first) || seen.contains(entry.first)
            || m_connection.one(QStringLiteral("volumes"), entry.second)
                   .value(QStringLiteral("project_id")).toString() != project_id) return false;
        seen.insert(entry.first);
    }
    if (!m_connection.begin()) return false;
    for (int i = 0; i < chapter_volume_order.size(); ++i) {
        const auto &entry = chapter_volume_order.at(i);
        if (!m_connection.execute(QStringLiteral("UPDATE chapters SET volume_id=?, sort_order=?, "
                                                 "updated_at_ms=? WHERE id=?"),
                                  {entry.second, i, QDateTime::currentMSecsSinceEpoch(), entry.first})) {
            m_connection.rollback(); return false;
        }
    }
    if (!m_connection.commit()) { m_connection.rollback(); return false; }
    return true;
}
bool WritingRepository::reorderScenes(const QString &chapter_id, const QStringList &scene_ids)
{
    const auto rows = m_connection.query(QStringLiteral("SELECT id FROM scenes WHERE chapter_id=?"), {chapter_id});
    if (!sameIds(rows, scene_ids) || !m_connection.begin()) return false;
    for (int i = 0; i < scene_ids.size(); ++i)
        if (!updateScene(scene_ids.at(i), {{QStringLiteral("sort_order"), i}})) {
            m_connection.rollback(); return false;
        }
    if (!m_connection.commit()) { m_connection.rollback(); return false; }
    return true;
}
bool WritingRepository::reorderBeats(const QString &scene_id, const QStringList &beat_ids)
{
    const auto rows = m_connection.query(QStringLiteral("SELECT id FROM scene_beats WHERE scene_id=?"), {scene_id});
    if (!sameIds(rows, beat_ids) || !m_connection.begin()) return false;
    for (int i = 0; i < beat_ids.size(); ++i)
        if (!updateBeat(beat_ids.at(i), {{QStringLiteral("sort_order"), i}})) {
            m_connection.rollback(); return false;
        }
    if (!m_connection.commit()) { m_connection.rollback(); return false; }
    return true;
}

bool WritingRepository::deleteInteraction(const QString &interaction_id)
{
    if (interaction(interaction_id).isEmpty() || !m_connection.begin()) return false;
    if (!m_connection.execute(QStringLiteral("DELETE FROM scene_interaction_relations WHERE interaction_id=?"), {interaction_id})
        || !m_connection.remove(QStringLiteral("scene_interactions"), interaction_id)) {
        m_connection.rollback(); return false;
    }
    if (!m_connection.commit()) { m_connection.rollback(); return false; }
    return true;
}

bool WritingRepository::deleteBeat(const QString &beat_id)
{
    if (beat(beat_id).isEmpty() || !m_connection.begin()) return false;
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
    if (scene(scene_id).isEmpty() || !m_connection.begin()) return false;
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
    if (chapter(chapter_id).isEmpty() || !m_connection.begin()) return false;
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
