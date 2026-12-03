#include "ProjectRepository.h"
#include "conn/SqliteConnection.h"

#include <QDateTime>
#include <QSet>

namespace {
const QStringList projectFields{
    QStringLiteral("title"), QStringLiteral("genre"), QStringLiteral("theme"),
    QStringLiteral("pov"), QStringLiteral("writing_style"), QStringLiteral("synopsis"),
    QStringLiteral("ai_rules"), QStringLiteral("master_outline"),
    QStringLiteral("target_word_count"), QStringLiteral("writing_status"),
    QStringLiteral("sort_order"), QStringLiteral("last_opened_at_ms")};
const QStringList volumeFields{QStringLiteral("title"), QStringLiteral("outline_text"),
                               QStringLiteral("sort_order")};
}

ProjectRepository::ProjectRepository(SqliteConnection &connection) : m_connection(connection) {}

QVector<QVariantMap> ProjectRepository::projects(bool include_archived)
{
    return m_connection.query(QStringLiteral("SELECT * FROM projects %1 "
                                             "ORDER BY sort_order, created_at_ms, id")
                                  .arg(include_archived ? QString() : QStringLiteral("WHERE is_archive=0")));
}

QVariantMap ProjectRepository::project(const QString &project_id)
{
    return m_connection.one(QStringLiteral("projects"), project_id);
}

QString ProjectRepository::createProject(const QVariantMap &fields)
{
    return m_connection.create(QStringLiteral("projects"), fields, projectFields,
                               {QStringLiteral("title")});
}

bool ProjectRepository::updateProject(const QString &project_id, const QVariantMap &changes)
{
    return m_connection.update(QStringLiteral("projects"), project_id, changes, projectFields);
}

bool ProjectRepository::setProjectArchived(const QString &project_id, bool archived)
{
    return m_connection.setArchived(QStringLiteral("projects"), project_id, archived);
}

QVector<QVariantMap> ProjectRepository::volumes(const QString &project_id, bool include_archived)
{
    return m_connection.query(QStringLiteral("SELECT * FROM volumes WHERE project_id=? %1 "
                                             "ORDER BY sort_order, created_at_ms, id")
                                  .arg(include_archived ? QString() : QStringLiteral("AND is_archive=0")),
                              {project_id});
}

QVariantMap ProjectRepository::volume(const QString &volume_id)
{
    return m_connection.one(QStringLiteral("volumes"), volume_id);
}

QString ProjectRepository::createVolume(const QString &project_id, const QVariantMap &fields)
{
    QVariantMap row = fields;
    row.insert(QStringLiteral("project_id"), project_id);
    QStringList allowed = volumeFields;
    allowed.append(QStringLiteral("project_id"));
    return m_connection.create(QStringLiteral("volumes"), row, allowed,
                               {QStringLiteral("project_id"), QStringLiteral("title")});
}

bool ProjectRepository::updateVolume(const QString &volume_id, const QVariantMap &changes)
{
    return m_connection.update(QStringLiteral("volumes"), volume_id, changes, volumeFields);
}

bool ProjectRepository::setVolumeArchived(const QString &volume_id, bool archived)
{
    return m_connection.setArchived(QStringLiteral("volumes"), volume_id, archived);
}

bool ProjectRepository::createProjectWithFirstVolume(const QVariantMap &project_fields,
    const QVariantMap &volume_fields, QString &project_id, QString &volume_id)
{
    project_id.clear();
    volume_id.clear();
    if (!m_connection.begin()) return false;
    const QString new_project = createProject(project_fields);
    const QString new_volume = new_project.isEmpty() ? QString() : createVolume(new_project, volume_fields);
    if (new_volume.isEmpty()) { m_connection.rollback(); return false; }
    if (!m_connection.commit()) { m_connection.rollback(); return false; }
    project_id = new_project;
    volume_id = new_volume;
    return true;
}

bool ProjectRepository::reorderVolumes(const QString &project_id, const QStringList &volume_ids)
{
    const auto existing = volumes(project_id, true);
    if (existing.size() != volume_ids.size()) return false;
    QSet<QString> expected;
    for (const auto &row : existing) expected.insert(row.value(QStringLiteral("id")).toString());
    if (expected.size() != volume_ids.size()) return false;
    QSet<QString> seen;
    for (const QString &id : volume_ids) {
        if (!expected.contains(id) || seen.contains(id)) return false;
        seen.insert(id);
    }
    if (!m_connection.begin()) return false;
    for (int i = 0; i < volume_ids.size(); ++i) {
        if (!updateVolume(volume_ids.at(i), {{QStringLiteral("sort_order"), i}})) {
            m_connection.rollback();
            return false;
        }
    }
    if (!m_connection.commit()) { m_connection.rollback(); return false; }
    return true;
}

bool ProjectRepository::markProjectOpened(const QString &project_id)
{
    return updateProject(project_id, {{QStringLiteral("last_opened_at_ms"),
                                       QDateTime::currentMSecsSinceEpoch()}});
}

bool ProjectRepository::deleteVolume(const QString &volume_id)
{
    if (volume(volume_id).isEmpty() || !m_connection.begin()) return false;
    const QString child = QStringLiteral("SELECT id FROM chapters WHERE volume_id=?");
    const QStringList statements{
        QStringLiteral("DELETE FROM event_effects WHERE event_id IN (SELECT id FROM story_events WHERE chapter_id IN (%1))").arg(child),
        QStringLiteral("DELETE FROM scene_interaction_relations WHERE interaction_id IN (SELECT id FROM scene_interactions WHERE chapter_id IN (%1))").arg(child),
        QStringLiteral("DELETE FROM change_proposals WHERE chapter_id IN (%1)").arg(child),
        QStringLiteral("DELETE FROM story_events WHERE chapter_id IN (%1)").arg(child),
        QStringLiteral("DELETE FROM chapter_versions WHERE chapter_id IN (%1)").arg(child),
        QStringLiteral("DELETE FROM scene_beats WHERE chapter_id IN (%1)").arg(child),
        QStringLiteral("DELETE FROM scene_pov_personas WHERE chapter_id IN (%1)").arg(child),
        QStringLiteral("DELETE FROM scene_cast WHERE chapter_id IN (%1)").arg(child),
        QStringLiteral("DELETE FROM scene_interactions WHERE chapter_id IN (%1)").arg(child),
        QStringLiteral("DELETE FROM scenes WHERE chapter_id IN (%1)").arg(child),
        QStringLiteral("DELETE FROM chapter_cast WHERE chapter_id IN (%1)").arg(child),
        QStringLiteral("DELETE FROM chapters WHERE volume_id=?"),
        QStringLiteral("DELETE FROM volumes WHERE id=?")};
    for (const QString &sql : statements) {
        if (!m_connection.execute(sql, {volume_id})) { m_connection.rollback(); return false; }
    }
    if (!m_connection.commit()) { m_connection.rollback(); return false; }
    return true;
}

bool ProjectRepository::moveChaptersAndDeleteVolume(const QString &volume_id,
                                                     const QString &replacement_volume_id)
{
    const auto source = volume(volume_id);
    const auto target = volume(replacement_volume_id);
    if (source.isEmpty() || target.isEmpty() || volume_id == replacement_volume_id
        || source.value(QStringLiteral("project_id")) != target.value(QStringLiteral("project_id"))
        || !m_connection.begin()) return false;
    if (!m_connection.execute(QStringLiteral("UPDATE chapters SET volume_id=?, updated_at_ms=? "
                                             "WHERE volume_id=?"),
                              {replacement_volume_id, QDateTime::currentMSecsSinceEpoch(), volume_id})
        || !m_connection.remove(QStringLiteral("volumes"), volume_id)) {
        m_connection.rollback(); return false;
    }
    if (!m_connection.commit()) { m_connection.rollback(); return false; }
    return true;
}

bool ProjectRepository::deleteProject(const QString &project_id)
{
    if (project(project_id).isEmpty() || !m_connection.begin()) return false;
    const QStringList statements{
        QStringLiteral("DELETE FROM idea_usages WHERE project_id=?"),
        QStringLiteral("UPDATE ideas SET project_id=NULL WHERE project_id=?"),
        QStringLiteral("DELETE FROM event_effects WHERE project_id=?"),
        QStringLiteral("DELETE FROM scene_interaction_relations WHERE project_id=?"),
        QStringLiteral("DELETE FROM change_proposals WHERE project_id=?"),
        QStringLiteral("DELETE FROM story_events WHERE project_id=?"),
        QStringLiteral("DELETE FROM chapter_versions WHERE project_id=?"),
        QStringLiteral("DELETE FROM scene_beats WHERE project_id=?"),
        QStringLiteral("DELETE FROM scene_pov_personas WHERE project_id=?"),
        QStringLiteral("DELETE FROM scene_cast WHERE project_id=?"),
        QStringLiteral("DELETE FROM scene_interactions WHERE project_id=?"),
        QStringLiteral("DELETE FROM scenes WHERE project_id=?"),
        QStringLiteral("DELETE FROM chapter_cast WHERE project_id=?"),
        QStringLiteral("DELETE FROM character_capabilities WHERE project_id=?"),
        QStringLiteral("DELETE FROM important_items WHERE project_id=?"),
        QStringLiteral("DELETE FROM story_relations WHERE project_id=?"),
        QStringLiteral("DELETE FROM lore_entries WHERE project_id=?"),
        QStringLiteral("DELETE FROM chapters WHERE project_id=?"),
        QStringLiteral("DELETE FROM volumes WHERE project_id=?"),
        QStringLiteral("DELETE FROM personas WHERE project_id=?"),
        QStringLiteral("DELETE FROM projects WHERE id=?")};
    for (const QString &sql : statements) {
        if (!m_connection.execute(sql, {project_id})) { m_connection.rollback(); return false; }
    }
    if (!m_connection.commit()) { m_connection.rollback(); return false; }
    return true;
}
