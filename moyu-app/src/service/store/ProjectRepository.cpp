#include "ProjectRepository.h"
#include "conn/SqliteConnection.h"

#include <QDateTime>
#include <QSet>
#include <QUuid>
#include <stdexcept>

using moyu_generated::Project;
using moyu_generated::Volume;

ProjectRepository::ProjectRepository() : m_connection(SqliteConnection::instance()) {}

QString ProjectRepository::error() const { return m_connection.error(); }

QVector<Project> ProjectRepository::projects(bool include_archived)
{
    auto query = m_connection.query(QStringLiteral(
        "SELECT * FROM projects %1 ORDER BY sort_order, created_at_ms, id")
        .arg(include_archived ? QString() : QStringLiteral("WHERE is_archive=0")));
    if (!query.isActive()) throw std::runtime_error(m_connection.error().toStdString());
    return moyu_generated::mapping::mapAll(query, moyu_generated::mapping::projectFromRecord);
}

std::optional<Project> ProjectRepository::project(const QString &project_id)
{
    auto query = m_connection.query(
        QStringLiteral("SELECT * FROM projects WHERE id=? LIMIT 1"), {project_id});
    if (!query.isActive()) throw std::runtime_error(m_connection.error().toStdString());
    const auto rows = moyu_generated::mapping::mapAll(
        query, moyu_generated::mapping::projectFromRecord);
    if (rows.isEmpty()) return std::nullopt;
    return rows.first();
}

std::optional<Project> ProjectRepository::createProject(Project value)
{
    if (value.title.trimmed().isEmpty()
        || (value.target_word_count && *value.target_word_count < 0)) return std::nullopt;
    value.id = QUuid::createUuid().toString(QUuid::WithoutBraces);
    value.created_at_ms = QDateTime::currentMSecsSinceEpoch();
    value.updated_at_ms = value.created_at_ms;
    value.is_archive = false;
    value.archived_at_ms.reset();
    if (!m_connection.execute(QStringLiteral(
            "INSERT INTO projects (id,title,genre,theme,pov,writing_style,synopsis,"
            "ai_rules,master_outline,target_word_count,writing_status,sort_order,"
            "last_opened_at_ms,created_at_ms,updated_at_ms) "
            "VALUES (?,?,?,?,?,?,?,?,?,?,?,?,?,?,?)"),
            {value.id, value.title, value.genre, value.theme, value.pov,
             value.writing_style, value.synopsis, value.ai_rules, value.master_outline,
             value.target_word_count ? QVariant(*value.target_word_count) : QVariant{},
             value.writing_status, value.sort_order,
             value.last_opened_at_ms ? QVariant(*value.last_opened_at_ms) : QVariant{},
             value.created_at_ms, value.updated_at_ms})) return std::nullopt;
    return project(value.id);
}

bool ProjectRepository::updateProject(const Project &value)
{
    if (value.id.isEmpty() || value.title.trimmed().isEmpty()
        || (value.target_word_count && *value.target_word_count < 0)
        || !project(value.id)) return false;
    return m_connection.execute(QStringLiteral(
        "UPDATE projects SET title=?,genre=?,theme=?,pov=?,writing_style=?,"
        "synopsis=?,ai_rules=?,master_outline=?,target_word_count=?,"
        "writing_status=?,sort_order=?,last_opened_at_ms=?,updated_at_ms=? WHERE id=?"),
        {value.title, value.genre, value.theme, value.pov, value.writing_style,
         value.synopsis, value.ai_rules, value.master_outline,
         value.target_word_count ? QVariant(*value.target_word_count) : QVariant{},
         value.writing_status, value.sort_order,
         value.last_opened_at_ms ? QVariant(*value.last_opened_at_ms) : QVariant{},
         QDateTime::currentMSecsSinceEpoch(), value.id});
}

bool ProjectRepository::setProjectArchived(const QString &project_id, bool archived)
{
    const auto old = project(project_id);
    if (!old) return false;
    if (old->is_archive == archived) return true;
    const qint64 now = QDateTime::currentMSecsSinceEpoch();
    return m_connection.execute(QStringLiteral(
        "UPDATE projects SET is_archive=?,archived_at_ms=?,updated_at_ms=? WHERE id=?"),
        {archived ? 1 : 0, archived ? QVariant(now) : QVariant{}, now, project_id});
}

QVector<Volume> ProjectRepository::volumes(const QString &project_id, bool include_archived)
{
    auto query = m_connection.query(QStringLiteral(
        "SELECT * FROM volumes WHERE project_id=? %1 "
        "ORDER BY sort_order, created_at_ms, id")
        .arg(include_archived ? QString() : QStringLiteral("AND is_archive=0")),
        {project_id});
    if (!query.isActive()) throw std::runtime_error(m_connection.error().toStdString());
    return moyu_generated::mapping::mapAll(query, moyu_generated::mapping::volumeFromRecord);
}

std::optional<Volume> ProjectRepository::volume(const QString &volume_id)
{
    auto query = m_connection.query(
        QStringLiteral("SELECT * FROM volumes WHERE id=? LIMIT 1"), {volume_id});
    if (!query.isActive()) throw std::runtime_error(m_connection.error().toStdString());
    const auto rows = moyu_generated::mapping::mapAll(
        query, moyu_generated::mapping::volumeFromRecord);
    if (rows.isEmpty()) return std::nullopt;
    return rows.first();
}

std::optional<Volume> ProjectRepository::createVolume(Volume value)
{
    if (value.project_id.isEmpty() || value.title.trimmed().isEmpty()
        || !project(value.project_id))
        return std::nullopt;
    value.id = QUuid::createUuid().toString(QUuid::WithoutBraces);
    value.created_at_ms = QDateTime::currentMSecsSinceEpoch();
    value.updated_at_ms = value.created_at_ms;
    value.is_archive = false;
    value.archived_at_ms.reset();
    if (!m_connection.execute(QStringLiteral(
            "INSERT INTO volumes (id,project_id,title,outline_text,sort_order,"
            "created_at_ms,updated_at_ms) VALUES (?,?,?,?,?,?,?)"),
            {value.id, value.project_id, value.title, value.outline_text,
             value.sort_order, value.created_at_ms, value.updated_at_ms})) return std::nullopt;
    return volume(value.id);
}

bool ProjectRepository::updateVolume(const Volume &value)
{
    const auto old = volume(value.id);
    if (!old || old->project_id != value.project_id || value.title.trimmed().isEmpty())
        return false;
    return m_connection.execute(QStringLiteral(
        "UPDATE volumes SET title=?,outline_text=?,sort_order=?,updated_at_ms=? WHERE id=?"),
        {value.title, value.outline_text, value.sort_order,
         QDateTime::currentMSecsSinceEpoch(), value.id});
}

bool ProjectRepository::setVolumeArchived(const QString &volume_id, bool archived)
{
    const auto old = volume(volume_id);
    if (!old) return false;
    if (old->is_archive == archived) return true;
    const qint64 now = QDateTime::currentMSecsSinceEpoch();
    return m_connection.execute(QStringLiteral(
        "UPDATE volumes SET is_archive=?,archived_at_ms=?,updated_at_ms=? WHERE id=?"),
        {archived ? 1 : 0, archived ? QVariant(now) : QVariant{}, now, volume_id});
}

bool ProjectRepository::createProjectWithFirstVolume(Project project_value,
    Volume volume_value, Project &created_project, Volume &created_volume)
{
    if (!m_connection.begin()) return false;
    const auto new_project = createProject(project_value);
    if (!new_project) { m_connection.rollback(); return false; }
    volume_value.project_id = new_project->id;
    const auto new_volume = createVolume(volume_value);
    if (!new_volume) { m_connection.rollback(); return false; }
    if (!m_connection.commit()) { m_connection.rollback(); return false; }
    created_project = *new_project;
    created_volume = *new_volume;
    return true;
}

bool ProjectRepository::reorderVolumes(const QString &project_id, const QStringList &volume_ids)
{
    const auto existing = volumes(project_id, true);
    if (existing.size() != volume_ids.size()) return false;
    QSet<QString> expected;
    for (const Volume &row : existing) expected.insert(row.id);
    if (expected.size() != volume_ids.size()) return false;
    QSet<QString> seen;
    for (const QString &id : volume_ids) {
        if (!expected.contains(id) || seen.contains(id)) return false;
        seen.insert(id);
    }
    if (!m_connection.begin()) return false;
    for (int i = 0; i < volume_ids.size(); ++i) {
        if (!m_connection.execute(QStringLiteral(
                "UPDATE volumes SET sort_order=?,updated_at_ms=? WHERE id=?"),
                {i, QDateTime::currentMSecsSinceEpoch(), volume_ids.at(i)})) {
            m_connection.rollback();
            return false;
        }
    }
    if (!m_connection.commit()) { m_connection.rollback(); return false; }
    return true;
}

bool ProjectRepository::markProjectOpened(const QString &project_id)
{
    if (!project(project_id)) return false;
    const qint64 now = QDateTime::currentMSecsSinceEpoch();
    return m_connection.execute(QStringLiteral(
        "UPDATE projects SET last_opened_at_ms=?,updated_at_ms=? WHERE id=?"),
        {now, now, project_id});
}

bool ProjectRepository::deleteVolume(const QString &volume_id)
{
    if (!volume(volume_id) || !m_connection.begin()) return false;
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
    if (!source || !target || volume_id == replacement_volume_id
        || source->project_id != target->project_id || !m_connection.begin()) return false;
    if (!m_connection.execute(QStringLiteral(
            "UPDATE chapters SET volume_id=?,updated_at_ms=? WHERE volume_id=?"),
            {replacement_volume_id, QDateTime::currentMSecsSinceEpoch(), volume_id})
        || !m_connection.execute(QStringLiteral("DELETE FROM volumes WHERE id=?"), {volume_id})) {
        m_connection.rollback();
        return false;
    }
    if (!m_connection.commit()) { m_connection.rollback(); return false; }
    return true;
}

bool ProjectRepository::deleteProject(const QString &project_id)
{
    if (!project(project_id) || !m_connection.begin()) return false;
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
