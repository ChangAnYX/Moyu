#include "TimelineRepository.h"
#include "conn/SqliteConnection.h"

#include <QDateTime>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QSet>
#include <QUuid>

using moyu_generated::ChangeProposal;
using moyu_generated::EventEffect;
using moyu_generated::StoryEvent;

TimelineRepository::TimelineRepository() : m_connection(SqliteConnection::instance()) {}

bool TimelineRepository::validLocation(
    const QString &chapter_id, const std::optional<QString> &scene_id,
    const std::optional<QString> &beat_id)
{
    auto chapter = m_connection.query(QStringLiteral("SELECT id FROM chapters WHERE id=? LIMIT 1"),
                                      {chapter_id});
    if (!chapter.next()) return false;
    if (scene_id && !scene_id->isEmpty()) {
        auto scene = m_connection.query(QStringLiteral("SELECT chapter_id FROM scenes WHERE id=? LIMIT 1"),
                                        {*scene_id});
        if (!scene.next() || scene.value(0).toString() != chapter_id) return false;
    } else if (beat_id && !beat_id->isEmpty()) {
        return false;
    }
    if (beat_id && !beat_id->isEmpty()) {
        auto beat = m_connection.query(QStringLiteral("SELECT scene_id FROM scene_beats WHERE id=? LIMIT 1"),
                                       {*beat_id});
        if (!beat.next() || beat.value(0).toString() != *scene_id) return false;
    }
    return true;
}

QVector<ChangeProposal> TimelineRepository::proposals(const QString &chapter_id, bool include_archived)
{
    auto query = m_connection.query(QStringLiteral(
        "SELECT * FROM change_proposals WHERE chapter_id=? %1 ORDER BY created_at_ms,id")
        .arg(include_archived ? QString() : QStringLiteral("AND is_archive=0")), {chapter_id});
    return moyu_generated::mapping::mapAll(query, moyu_generated::mapping::changeProposalFromRecord);
}

std::optional<ChangeProposal> TimelineRepository::proposal(const QString &proposal_id)
{
    auto query = m_connection.query(QStringLiteral("SELECT * FROM change_proposals WHERE id=? LIMIT 1"),
                                    {proposal_id});
    const auto rows = moyu_generated::mapping::mapAll(query, moyu_generated::mapping::changeProposalFromRecord);
    if (rows.isEmpty()) return std::nullopt;
    return rows.first();
}

std::optional<ChangeProposal> TimelineRepository::createProposal(ChangeProposal value)
{
    if (value.title.trimmed().isEmpty()
        || !validLocation(value.chapter_id, value.scene_id, value.beat_id)) return std::nullopt;
    auto parent = m_connection.query(QStringLiteral("SELECT project_id FROM chapters WHERE id=? LIMIT 1"),
                                     {value.chapter_id});
    if (!parent.next()) return std::nullopt;
    value.project_id = parent.value(0).toString();
    value.id = QUuid::createUuid().toString(QUuid::WithoutBraces);
    value.created_at_ms = QDateTime::currentMSecsSinceEpoch();
    value.updated_at_ms = value.created_at_ms;
    value.is_archive = false;
    value.archived_at_ms.reset();
    if (!m_connection.execute(QStringLiteral(
        "INSERT INTO change_proposals (id,project_id,chapter_id,scene_id,beat_id,title,"
        "note,effects_json,created_at_ms,updated_at_ms) VALUES (?,?,?,?,?,?,?,?,?,?)"),
        {value.id, value.project_id, value.chapter_id,
         value.scene_id ? QVariant(*value.scene_id) : QVariant{},
         value.beat_id ? QVariant(*value.beat_id) : QVariant{},
         value.title, value.note, value.effects_json, value.created_at_ms, value.updated_at_ms}))
        return std::nullopt;
    return proposal(value.id);
}

bool TimelineRepository::updateProposal(const ChangeProposal &value)
{
    const auto old = proposal(value.id);
    if (!old || value.title.trimmed().isEmpty()
        || !validLocation(old->chapter_id, value.scene_id, value.beat_id)) return false;
    return m_connection.execute(QStringLiteral(
        "UPDATE change_proposals SET scene_id=?,beat_id=?,title=?,note=?,effects_json=?,"
        "updated_at_ms=? WHERE id=?"),
        {value.scene_id ? QVariant(*value.scene_id) : QVariant{},
         value.beat_id ? QVariant(*value.beat_id) : QVariant{},
         value.title, value.note, value.effects_json,
         QDateTime::currentMSecsSinceEpoch(), value.id});
}

bool TimelineRepository::setProposalArchived(const QString &proposal_id, bool archived)
{
    const auto old = proposal(proposal_id);
    if (!old) return false;
    if (old->is_archive == archived) return true;
    const qint64 now = QDateTime::currentMSecsSinceEpoch();
    return m_connection.execute(QStringLiteral(
        "UPDATE change_proposals SET is_archive=?,archived_at_ms=?,updated_at_ms=? WHERE id=?"),
        {archived ? 1 : 0, archived ? QVariant(now) : QVariant{}, now, proposal_id});
}

bool TimelineRepository::deleteProposal(const QString &proposal_id)
{
    if (!proposal(proposal_id)) return false;
    return m_connection.execute(QStringLiteral("DELETE FROM change_proposals WHERE id=?"), {proposal_id});
}

QVector<StoryEvent> TimelineRepository::events(const QString &chapter_id, bool include_archived)
{
    auto query = m_connection.query(QStringLiteral(
        "SELECT * FROM story_events WHERE chapter_id=? %1 "
        "ORDER BY event_order,created_at_ms,id")
        .arg(include_archived ? QString() : QStringLiteral("AND is_archive=0")), {chapter_id});
    return moyu_generated::mapping::mapAll(query, moyu_generated::mapping::storyEventFromRecord);
}

std::optional<StoryEvent> TimelineRepository::event(const QString &event_id)
{
    auto query = m_connection.query(QStringLiteral("SELECT * FROM story_events WHERE id=? LIMIT 1"),
                                    {event_id});
    const auto rows = moyu_generated::mapping::mapAll(query, moyu_generated::mapping::storyEventFromRecord);
    if (rows.isEmpty()) return std::nullopt;
    return rows.first();
}

std::optional<StoryEvent> TimelineRepository::createEvent(StoryEvent value)
{
    if (value.title.trimmed().isEmpty()
        || !validLocation(value.chapter_id, value.scene_id, value.beat_id)) return std::nullopt;
    auto parent = m_connection.query(QStringLiteral("SELECT project_id FROM chapters WHERE id=? LIMIT 1"),
                                     {value.chapter_id});
    if (!parent.next()) return std::nullopt;
    value.project_id = parent.value(0).toString();
    value.id = QUuid::createUuid().toString(QUuid::WithoutBraces);
    value.created_at_ms = QDateTime::currentMSecsSinceEpoch();
    value.updated_at_ms = value.created_at_ms;
    value.is_archive = false;
    value.archived_at_ms.reset();
    if (!m_connection.execute(QStringLiteral(
        "INSERT INTO story_events (id,project_id,chapter_id,scene_id,beat_id,event_order,"
        "title,note,created_at_ms,updated_at_ms) VALUES (?,?,?,?,?,?,?,?,?,?)"),
        {value.id, value.project_id, value.chapter_id,
         value.scene_id ? QVariant(*value.scene_id) : QVariant{},
         value.beat_id ? QVariant(*value.beat_id) : QVariant{},
         value.event_order, value.title, value.note, value.created_at_ms, value.updated_at_ms}))
        return std::nullopt;
    return event(value.id);
}

bool TimelineRepository::updateEvent(const StoryEvent &value)
{
    const auto old = event(value.id);
    if (!old || value.title.trimmed().isEmpty()
        || !validLocation(old->chapter_id, value.scene_id, value.beat_id)) return false;
    return m_connection.execute(QStringLiteral(
        "UPDATE story_events SET scene_id=?,beat_id=?,event_order=?,title=?,note=?,"
        "updated_at_ms=? WHERE id=?"),
        {value.scene_id ? QVariant(*value.scene_id) : QVariant{},
         value.beat_id ? QVariant(*value.beat_id) : QVariant{},
         value.event_order, value.title, value.note,
         QDateTime::currentMSecsSinceEpoch(), value.id});
}

bool TimelineRepository::setEventArchived(const QString &event_id, bool archived)
{
    const auto old = event(event_id);
    if (!old || !m_connection.begin()) return false;
    const qint64 now = QDateTime::currentMSecsSinceEpoch();
    if (!m_connection.execute(QStringLiteral(
            "UPDATE story_events SET is_archive=?,archived_at_ms=?,updated_at_ms=? WHERE id=?"),
            {archived ? 1 : 0, archived ? QVariant(now) : QVariant{}, now, event_id})
        || !m_connection.execute(QStringLiteral(
            "UPDATE event_effects SET is_archive=?,archived_at_ms=?,updated_at_ms=? "
            "WHERE event_id=? AND is_archive<>?"),
            {archived ? 1 : 0, archived ? QVariant(now) : QVariant{}, now, event_id,
             archived ? 1 : 0})) {
        m_connection.rollback();
        return false;
    }
    if (!m_connection.commit()) { m_connection.rollback(); return false; }
    return true;
}

bool TimelineRepository::deleteEvent(const QString &event_id)
{
    if (!event(event_id) || !m_connection.begin()) return false;
    if (!m_connection.execute(QStringLiteral("DELETE FROM event_effects WHERE event_id=?"), {event_id})
        || !m_connection.execute(QStringLiteral("DELETE FROM story_events WHERE id=?"), {event_id})) {
        m_connection.rollback();
        return false;
    }
    if (!m_connection.commit()) { m_connection.rollback(); return false; }
    return true;
}

QVector<EventEffect> TimelineRepository::effects(const QString &event_id, bool include_archived)
{
    auto query = m_connection.query(QStringLiteral(
        "SELECT * FROM event_effects WHERE event_id=? %1 ORDER BY sort_order")
        .arg(include_archived ? QString() : QStringLiteral("AND is_archive=0")), {event_id});
    return moyu_generated::mapping::mapAll(query, moyu_generated::mapping::eventEffectFromRecord);
}

bool TimelineRepository::insertEffects(
    const StoryEvent &parent, const QVector<EventEffect> &effect_fields)
{
    const qint64 now = QDateTime::currentMSecsSinceEpoch();
    for (int i = 0; i < effect_fields.size(); ++i) {
        const EventEffect &effect = effect_fields.at(i);
        if (effect.effect_type.isEmpty() || effect.target_id.isEmpty()) return false;
        if (!m_connection.execute(QStringLiteral(
                "INSERT INTO event_effects (project_id,event_id,sort_order,effect_type,"
                "target_id,payload_json,created_at_ms,updated_at_ms) VALUES (?,?,?,?,?,?,?,?)"),
                {parent.project_id, parent.id, i, effect.effect_type, effect.target_id,
                 effect.payload_json.isEmpty() ? QStringLiteral("{}") : effect.payload_json,
                 now, now})) return false;
    }
    return true;
}

std::optional<StoryEvent> TimelineRepository::createEventWithEffects(
    StoryEvent value, const QVector<EventEffect> &effect_fields)
{
    if (!m_connection.begin()) return std::nullopt;
    const auto created = createEvent(value);
    if (!created || !insertEffects(*created, effect_fields)) {
        m_connection.rollback();
        return std::nullopt;
    }
    if (!m_connection.commit()) { m_connection.rollback(); return std::nullopt; }
    return created;
}

bool TimelineRepository::replaceEventEffects(
    const QString &event_id, const QVector<EventEffect> &effect_fields)
{
    const auto parent = event(event_id);
    if (!parent || !m_connection.begin()) return false;
    if (!m_connection.execute(QStringLiteral("DELETE FROM event_effects WHERE event_id=?"), {event_id})
        || !insertEffects(*parent, effect_fields)) {
        m_connection.rollback();
        return false;
    }
    if (!m_connection.commit()) { m_connection.rollback(); return false; }
    return true;
}

std::optional<StoryEvent> TimelineRepository::confirmProposal(const QString &proposal_id)
{
    const auto draft = proposal(proposal_id);
    if (!draft || draft->is_archive) return std::nullopt;
    const QJsonDocument payload = QJsonDocument::fromJson(draft->effects_json.toUtf8());
    if (!payload.isArray()) return std::nullopt;
    QVector<EventEffect> items;
    for (const QJsonValue &item : payload.array()) {
        if (!item.isObject()) return std::nullopt;
        const QJsonObject object = item.toObject();
        EventEffect effect;
        effect.effect_type = object.value(QStringLiteral("effect_type")).toString();
        effect.target_id = object.value(QStringLiteral("target_id")).toString();
        effect.payload_json = object.value(QStringLiteral("payload_json")).toString(QStringLiteral("{}"));
        items.append(effect);
    }
    StoryEvent value;
    value.chapter_id = draft->chapter_id;
    value.scene_id = draft->scene_id;
    value.beat_id = draft->beat_id;
    value.title = draft->title;
    value.note = draft->note;
    return confirmProposal(proposal_id, value, items);
}

std::optional<StoryEvent> TimelineRepository::confirmProposal(
    const QString &proposal_id, StoryEvent value, const QVector<EventEffect> &effect_fields)
{
    const auto draft = proposal(proposal_id);
    if (!draft || draft->is_archive || !m_connection.begin()) return std::nullopt;
    value.chapter_id = draft->chapter_id;
    const auto created = createEvent(value);
    if (!created || !insertEffects(*created, effect_fields)
        || !m_connection.execute(QStringLiteral("DELETE FROM change_proposals WHERE id=?"),
                                 {proposal_id})) {
        m_connection.rollback();
        return std::nullopt;
    }
    if (!m_connection.commit()) { m_connection.rollback(); return std::nullopt; }
    return created;
}

QVector<EventWithEffects> TimelineRepository::eventsWithEffects(const QString &project_id)
{
    auto query = m_connection.query(QStringLiteral(
        "SELECT e.* FROM story_events e JOIN chapters c ON c.id=e.chapter_id "
        "WHERE e.project_id=? AND e.is_archive=0 "
        "ORDER BY c.sort_order,e.event_order,e.created_at_ms,e.id"), {project_id});
    const auto rows = moyu_generated::mapping::mapAll(query, moyu_generated::mapping::storyEventFromRecord);
    QVector<EventWithEffects> result;
    result.reserve(rows.size());
    for (const StoryEvent &row : rows)
        result.append(EventWithEffects{row, effects(row.id)});
    return result;
}

bool TimelineRepository::reorderEvents(const QString &chapter_id, const QStringList &event_ids)
{
    const auto rows = events(chapter_id, true);
    if (rows.size() != event_ids.size()) return false;
    QSet<QString> expected;
    for (const StoryEvent &row : rows) expected.insert(row.id);
    QSet<QString> actual(event_ids.cbegin(), event_ids.cend());
    if (expected.size() != event_ids.size() || actual != expected || !m_connection.begin())
        return false;
    for (int i = 0; i < event_ids.size(); ++i) {
        if (!m_connection.execute(QStringLiteral(
                "UPDATE story_events SET event_order=?,updated_at_ms=? WHERE id=?"),
                {i, QDateTime::currentMSecsSinceEpoch(), event_ids.at(i)})) {
            m_connection.rollback();
            return false;
        }
    }
    if (!m_connection.commit()) { m_connection.rollback(); return false; }
    return true;
}
