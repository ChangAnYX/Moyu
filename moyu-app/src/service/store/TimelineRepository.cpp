#include "TimelineRepository.h"
#include "conn/SqliteConnection.h"

#include <QDateTime>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QSet>

namespace {
const QStringList proposalFields{QStringLiteral("scene_id"), QStringLiteral("beat_id"),
    QStringLiteral("title"), QStringLiteral("note"), QStringLiteral("effects_json")};
const QStringList eventFields{QStringLiteral("scene_id"), QStringLiteral("beat_id"),
    QStringLiteral("event_order"), QStringLiteral("title"), QStringLiteral("note")};
}

TimelineRepository::TimelineRepository(SqliteConnection &connection) : m_connection(connection) {}

bool TimelineRepository::validLocation(const QString &chapter_id, const QVariantMap &fields)
{
    const auto chapter = m_connection.one(QStringLiteral("chapters"), chapter_id);
    if (chapter.isEmpty()) return false;
    const QString sceneId = fields.value(QStringLiteral("scene_id")).toString();
    const QString beatId = fields.value(QStringLiteral("beat_id")).toString();
    if (!sceneId.isEmpty()
        && m_connection.one(QStringLiteral("scenes"), sceneId).value(QStringLiteral("chapter_id")) != chapter_id)
        return false;
    if (!beatId.isEmpty()) {
        if (sceneId.isEmpty()) return false;
        const auto beat = m_connection.one(QStringLiteral("scene_beats"), beatId);
        if (beat.value(QStringLiteral("scene_id")) != sceneId) return false;
    }
    return true;
}

QVector<QVariantMap> TimelineRepository::proposals(const QString &chapter_id, bool include_archived)
{
    return m_connection.query(QStringLiteral("SELECT * FROM change_proposals WHERE chapter_id=? %1 "
                                             "ORDER BY created_at_ms, id")
                                  .arg(include_archived ? QString() : QStringLiteral("AND is_archive=0")),
                              {chapter_id});
}
QVariantMap TimelineRepository::proposal(const QString &proposal_id)
{ return m_connection.one(QStringLiteral("change_proposals"), proposal_id); }
QString TimelineRepository::createProposal(const QString &chapter_id, const QVariantMap &fields)
{
    if (!validLocation(chapter_id, fields)) return {};
    const auto chapter = m_connection.one(QStringLiteral("chapters"), chapter_id);
    QVariantMap row = fields;
    row.insert(QStringLiteral("chapter_id"), chapter_id);
    row.insert(QStringLiteral("project_id"), chapter.value(QStringLiteral("project_id")));
    QStringList allowed = proposalFields;
    allowed << QStringLiteral("chapter_id") << QStringLiteral("project_id");
    return m_connection.create(QStringLiteral("change_proposals"), row, allowed,
                               {QStringLiteral("chapter_id"), QStringLiteral("project_id"),
                                QStringLiteral("title")});
}
bool TimelineRepository::updateProposal(const QString &proposal_id, const QVariantMap &changes)
{
    const auto old = proposal(proposal_id);
    if (old.isEmpty()) return false;
    QVariantMap location{{QStringLiteral("scene_id"), changes.value(QStringLiteral("scene_id"), old.value(QStringLiteral("scene_id")))},
                         {QStringLiteral("beat_id"), changes.value(QStringLiteral("beat_id"), old.value(QStringLiteral("beat_id")))}};
    return validLocation(old.value(QStringLiteral("chapter_id")).toString(), location)
        && m_connection.update(QStringLiteral("change_proposals"), proposal_id, changes, proposalFields);
}
bool TimelineRepository::setProposalArchived(const QString &proposal_id, bool archived)
{ return m_connection.setArchived(QStringLiteral("change_proposals"), proposal_id, archived); }
bool TimelineRepository::deleteProposal(const QString &proposal_id)
{ return m_connection.remove(QStringLiteral("change_proposals"), proposal_id); }

QVector<QVariantMap> TimelineRepository::events(const QString &chapter_id, bool include_archived)
{
    return m_connection.query(QStringLiteral("SELECT * FROM story_events WHERE chapter_id=? %1 "
                                             "ORDER BY event_order, created_at_ms, id")
                                  .arg(include_archived ? QString() : QStringLiteral("AND is_archive=0")),
                              {chapter_id});
}
QVariantMap TimelineRepository::event(const QString &event_id)
{ return m_connection.one(QStringLiteral("story_events"), event_id); }
QString TimelineRepository::createEvent(const QString &chapter_id, const QVariantMap &fields)
{
    if (!validLocation(chapter_id, fields)) return {};
    const auto chapter = m_connection.one(QStringLiteral("chapters"), chapter_id);
    QVariantMap row = fields;
    row.insert(QStringLiteral("chapter_id"), chapter_id);
    row.insert(QStringLiteral("project_id"), chapter.value(QStringLiteral("project_id")));
    QStringList allowed = eventFields;
    allowed << QStringLiteral("chapter_id") << QStringLiteral("project_id");
    return m_connection.create(QStringLiteral("story_events"), row, allowed,
                               {QStringLiteral("chapter_id"), QStringLiteral("project_id"),
                                QStringLiteral("title")});
}
bool TimelineRepository::updateEvent(const QString &event_id, const QVariantMap &changes)
{
    const auto old = event(event_id);
    if (old.isEmpty()) return false;
    QVariantMap location{{QStringLiteral("scene_id"), changes.value(QStringLiteral("scene_id"), old.value(QStringLiteral("scene_id")))},
                         {QStringLiteral("beat_id"), changes.value(QStringLiteral("beat_id"), old.value(QStringLiteral("beat_id")))}};
    return validLocation(old.value(QStringLiteral("chapter_id")).toString(), location)
        && m_connection.update(QStringLiteral("story_events"), event_id, changes, eventFields);
}
bool TimelineRepository::setEventArchived(const QString &event_id, bool archived)
{
    const auto old = event(event_id);
    if (old.isEmpty() || !m_connection.begin()) return false;
    const qint64 now = QDateTime::currentMSecsSinceEpoch();
    if (!m_connection.setArchived(QStringLiteral("story_events"), event_id, archived)
        || !m_connection.execute(QStringLiteral("UPDATE event_effects SET is_archive=?, archived_at_ms=?, "
                                                "updated_at_ms=? WHERE event_id=? AND is_archive<>?"),
                                 {archived ? 1 : 0, archived ? QVariant(now) : QVariant{}, now,
                                  event_id, archived ? 1 : 0})) {
        m_connection.rollback(); return false;
    }
    if (!m_connection.commit()) { m_connection.rollback(); return false; }
    return true;
}
bool TimelineRepository::deleteEvent(const QString &event_id)
{
    if (event(event_id).isEmpty() || !m_connection.begin()) return false;
    if (!m_connection.execute(QStringLiteral("DELETE FROM event_effects WHERE event_id=?"), {event_id})
        || !m_connection.remove(QStringLiteral("story_events"), event_id)) {
        m_connection.rollback(); return false;
    }
    if (!m_connection.commit()) { m_connection.rollback(); return false; }
    return true;
}
QVector<QVariantMap> TimelineRepository::effects(const QString &event_id, bool include_archived)
{
    return m_connection.query(QStringLiteral("SELECT * FROM event_effects WHERE event_id=? %1 "
                                             "ORDER BY sort_order")
                                  .arg(include_archived ? QString() : QStringLiteral("AND is_archive=0")),
                              {event_id});
}

bool TimelineRepository::insertEffects(const QString &event_id,
                                        const QVector<QVariantMap> &effect_fields)
{
    const auto parent = event(event_id);
    if (parent.isEmpty()) return false;
    const qint64 now = QDateTime::currentMSecsSinceEpoch();
    for (int i = 0; i < effect_fields.size(); ++i) {
        const auto &effect = effect_fields.at(i);
        if (effect.value(QStringLiteral("effect_type")).toString().isEmpty()
            || effect.value(QStringLiteral("target_id")).toString().isEmpty()) return false;
        for (auto it = effect.cbegin(); it != effect.cend(); ++it)
            if (it.key() != QLatin1String("effect_type") && it.key() != QLatin1String("target_id")
                && it.key() != QLatin1String("payload_json")) return false;
        if (!m_connection.execute(QStringLiteral("INSERT INTO event_effects "
                                                 "(project_id,event_id,sort_order,effect_type,target_id,payload_json,created_at_ms,updated_at_ms) "
                                                 "VALUES (?,?,?,?,?,?,?,?)"),
                                  {parent.value(QStringLiteral("project_id")), event_id, i,
                                   effect.value(QStringLiteral("effect_type")),
                                   effect.value(QStringLiteral("target_id")),
                                   effect.value(QStringLiteral("payload_json"), QStringLiteral("{}")),
                                   now, now})) return false;
    }
    return true;
}

QString TimelineRepository::createEventWithEffects(const QString &chapter_id,
    const QVariantMap &event_fields, const QVector<QVariantMap> &effect_fields)
{
    if (!m_connection.begin()) return {};
    const QString id = createEvent(chapter_id, event_fields);
    if (id.isEmpty() || !insertEffects(id, effect_fields)) { m_connection.rollback(); return {}; }
    if (!m_connection.commit()) { m_connection.rollback(); return {}; }
    return id;
}
bool TimelineRepository::replaceEventEffects(const QString &event_id,
                                              const QVector<QVariantMap> &effect_fields)
{
    if (event(event_id).isEmpty() || !m_connection.begin()) return false;
    if (!m_connection.execute(QStringLiteral("DELETE FROM event_effects WHERE event_id=?"), {event_id})
        || !insertEffects(event_id, effect_fields)) { m_connection.rollback(); return false; }
    if (!m_connection.commit()) { m_connection.rollback(); return false; }
    return true;
}

QString TimelineRepository::confirmProposal(const QString &proposal_id)
{
    const auto draft = proposal(proposal_id);
    if (draft.isEmpty() || draft.value(QStringLiteral("is_archive")).toBool()) return {};
    const auto payload = QJsonDocument::fromJson(draft.value(QStringLiteral("effects_json")).toByteArray());
    if (!payload.isArray()) return {};
    QVector<QVariantMap> items;
    for (const auto &value : payload.array()) items.append(value.toObject().toVariantMap());
    if (!m_connection.begin()) return {};
    const QString id = createEvent(draft.value(QStringLiteral("chapter_id")).toString(),
        {{QStringLiteral("scene_id"), draft.value(QStringLiteral("scene_id"))},
         {QStringLiteral("beat_id"), draft.value(QStringLiteral("beat_id"))},
         {QStringLiteral("title"), draft.value(QStringLiteral("title"))},
         {QStringLiteral("note"), draft.value(QStringLiteral("note"))}});
    if (id.isEmpty() || !insertEffects(id, items)
        || !m_connection.remove(QStringLiteral("change_proposals"), proposal_id)) {
        m_connection.rollback(); return {};
    }
    if (!m_connection.commit()) { m_connection.rollback(); return {}; }
    return id;
}

QString TimelineRepository::confirmProposal(const QString &proposal_id,
    const QVariantMap &event_fields, const QVector<QVariantMap> &effect_fields)
{
    const auto draft = proposal(proposal_id);
    if (draft.isEmpty() || draft.value(QStringLiteral("is_archive")).toBool()
        || !m_connection.begin()) return {};
    const QString id = createEvent(draft.value(QStringLiteral("chapter_id")).toString(), event_fields);
    if (id.isEmpty() || !insertEffects(id, effect_fields)
        || !m_connection.remove(QStringLiteral("change_proposals"), proposal_id)) {
        m_connection.rollback(); return {};
    }
    if (!m_connection.commit()) { m_connection.rollback(); return {}; }
    return id;
}

QVector<QVariantMap> TimelineRepository::eventsWithEffects(const QString &project_id)
{
    auto rows = m_connection.query(QStringLiteral("SELECT e.* FROM story_events e "
        "JOIN chapters c ON c.id=e.chapter_id WHERE e.project_id=? AND e.is_archive=0 "
        "ORDER BY c.sort_order,e.event_order,e.created_at_ms,e.id"), {project_id});
    for (auto &row : rows) {
        QVariantList list;
        for (const auto &effect : effects(row.value(QStringLiteral("id")).toString())) list.append(effect);
        row.insert(QStringLiteral("effects"), list);
    }
    return rows;
}

bool TimelineRepository::reorderEvents(const QString &chapter_id, const QStringList &event_ids)
{
    const auto rows = events(chapter_id, true);
    if (rows.size() != event_ids.size()) return false;
    QSet<QString> expected;
    for (const auto &row : rows) expected.insert(row.value(QStringLiteral("id")).toString());
    QSet<QString> actual(event_ids.cbegin(), event_ids.cend());
    if (expected.size() != event_ids.size() || actual != expected || !m_connection.begin()) return false;
    for (int i = 0; i < event_ids.size(); ++i)
        if (!updateEvent(event_ids.at(i), {{QStringLiteral("event_order"), i}})) {
            m_connection.rollback(); return false;
        }
    if (!m_connection.commit()) { m_connection.rollback(); return false; }
    return true;
}
