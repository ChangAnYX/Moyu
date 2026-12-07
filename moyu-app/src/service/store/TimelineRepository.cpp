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
    auto chapter = m_connection.query(QStringLiteral(
        "SELECT c.id FROM chapters c JOIN volumes v ON v.id=c.volume_id "
        "WHERE c.id=? AND c.is_archive=0 AND v.is_archive=0 "
        "AND c.project_id=v.project_id LIMIT 1"), {chapter_id});
    if (!chapter.next()) return false;
    if (scene_id && !scene_id->isEmpty()) {
        auto scene = m_connection.query(QStringLiteral(
            "SELECT s.chapter_id FROM scenes s JOIN chapters c ON c.id=s.chapter_id "
            "WHERE s.id=? AND s.is_archive=0 AND s.project_id=c.project_id LIMIT 1"),
            {*scene_id});
        if (!scene.next() || scene.value(0).toString() != chapter_id) return false;
    } else if (beat_id && !beat_id->isEmpty()) {
        return false;
    }
    if (beat_id && !beat_id->isEmpty()) {
        auto beat = m_connection.query(QStringLiteral(
            "SELECT b.scene_id FROM scene_beats b JOIN scenes s ON s.id=b.scene_id "
            "WHERE b.id=? AND b.is_archive=0 AND b.project_id=s.project_id "
            "AND b.chapter_id=s.chapter_id LIMIT 1"), {*beat_id});
        if (!beat.next() || beat.value(0).toString() != *scene_id) return false;
    }
    return true;
}


std::optional<ChangeProposal> TimelineRepository::proposal(const QString &proposal_id)
{
    auto query = m_connection.query(QStringLiteral("SELECT * FROM change_proposals WHERE id=? LIMIT 1"),
                                    {proposal_id});
    const auto rows = moyu_generated::mapping::mapAll(query, moyu_generated::mapping::changeProposalFromRecord);
    if (rows.isEmpty()) return std::nullopt;
    return rows.first();
}

bool TimelineRepository::validEffect(const QString &project_id, const QString &type,
                                     const QString &target_id, const QString &payload_json)
{
    QString table;
    if (type == QLatin1String("character") || type == QLatin1String("knowledge")
        || type == QLatin1String("death")) table = QStringLiteral("personas");
    else if (type == QLatin1String("lore")) table = QStringLiteral("lore_entries");
    else if (type == QLatin1String("relation")) table = QStringLiteral("story_relations");
    else return false;
    const QJsonDocument payload = QJsonDocument::fromJson(payload_json.toUtf8());
    if (!payload.isObject() || target_id.isEmpty()) return false;
    auto query = m_connection.query(QStringLiteral(
        "SELECT 1 FROM %1 WHERE id=? AND project_id=? AND is_archive=0 LIMIT 1").arg(table),
        {target_id, project_id});
    if (!query.next()) return false;
    if (type == QLatin1String("knowledge")) {
        const QString observer = payload.object().value(QStringLiteral("observerId")).toString();
        if (observer == QLatin1String("reader")) return true;
        if (observer.isEmpty()) return false;
        auto observerQuery = m_connection.query(QStringLiteral(
            "SELECT 1 FROM personas WHERE id=? AND project_id=? AND is_archive=0 LIMIT 1"),
            {observer, project_id});
        return observerQuery.next();
    }
    return true;
}

bool TimelineRepository::validProposalEffects(const QString &project_id,
                                              const QString &effects_json)
{
    const QJsonDocument document = QJsonDocument::fromJson(effects_json.toUtf8());
    if (!document.isArray()) return false;
    for (const QJsonValue &entry : document.array()) {
        if (!entry.isObject()) return false;
        const QJsonObject effect = entry.toObject();
        if (!validEffect(project_id,
                         effect.value(QStringLiteral("effect_type")).toString(),
                         effect.value(QStringLiteral("target_id")).toString(),
                         effect.value(QStringLiteral("payload_json")).toString()))
            return false;
    }
    return true;
}

std::optional<ChangeProposal> TimelineRepository::createProposal(ChangeProposal value)
{
    if (value.title.trimmed().isEmpty()
        || !validLocation(value.chapter_id, value.scene_id, value.beat_id))
        return std::nullopt;
    auto parent = m_connection.query(QStringLiteral(
        "SELECT project_id FROM chapters WHERE id=? AND is_archive=0 LIMIT 1"),
        {value.chapter_id});
    if (!parent.next()) return std::nullopt;
    value.project_id = parent.value(0).toString();
    if (!validProposalEffects(value.project_id, value.effects_json)) return std::nullopt;
    if (value.note.isNull()) value.note = QStringLiteral("");
    value.id = QUuid::createUuid().toString(QUuid::WithoutBraces);
    value.created_at_ms = QDateTime::currentMSecsSinceEpoch();
    value.updated_at_ms = value.created_at_ms;
    if (!m_connection.execute(QStringLiteral(
            "INSERT INTO change_proposals (id,project_id,chapter_id,scene_id,beat_id,"
            "title,note,effects_json,created_at_ms,updated_at_ms) VALUES (?,?,?,?,?,?,?,?,?,?)"),
            {value.id, value.project_id, value.chapter_id,
             value.scene_id && !value.scene_id->isEmpty() ? QVariant(*value.scene_id) : QVariant{},
             value.beat_id && !value.beat_id->isEmpty() ? QVariant(*value.beat_id) : QVariant{},
             value.title.trimmed(), value.note, value.effects_json,
             value.created_at_ms, value.updated_at_ms}))
        return std::nullopt;
    return proposal(value.id);
}

std::optional<ChangeProposal> TimelineRepository::updateProposal(
    const QString &proposal_id, const QVariantMap &fields)
{
    const auto old = proposal(proposal_id);
    if (!old || old->is_archive || fields.isEmpty()) return std::nullopt;
    for (auto it = fields.cbegin(); it != fields.cend(); ++it)
        if (it.key() != QLatin1String("title") && it.key() != QLatin1String("note")
            && it.key() != QLatin1String("scene_id") && it.key() != QLatin1String("beat_id")
            && it.key() != QLatin1String("effects_json")) return std::nullopt;
    QVariantMap merged = old->toVarMap();
    for (auto it = fields.cbegin(); it != fields.cend(); ++it) merged.insert(it.key(), it.value());
    const ChangeProposal value = ChangeProposal::fromVarMap(merged);
    if (value.title.trimmed().isEmpty()
        || !validLocation(old->chapter_id, value.scene_id, value.beat_id)
        || !validProposalEffects(old->project_id, value.effects_json)) return std::nullopt;
    if (!m_connection.execute(QStringLiteral(
            "UPDATE change_proposals SET scene_id=?,beat_id=?,title=?,note=?,"
            "effects_json=?,updated_at_ms=? WHERE id=? AND is_archive=0"),
            {value.scene_id && !value.scene_id->isEmpty() ? QVariant(*value.scene_id) : QVariant{},
             value.beat_id && !value.beat_id->isEmpty() ? QVariant(*value.beat_id) : QVariant{},
             value.title.trimmed(), value.note, value.effects_json,
             QDateTime::currentMSecsSinceEpoch(), proposal_id})) return std::nullopt;
    return proposal(proposal_id);
}

bool TimelineRepository::deleteProposal(const QString &proposal_id)
{
    return proposal(proposal_id)
        && m_connection.execute(QStringLiteral("DELETE FROM change_proposals WHERE id=?"),
                                {proposal_id});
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
    auto last = m_connection.query(QStringLiteral(
        "SELECT COALESCE(MAX(event_order),-1)+1 FROM story_events WHERE chapter_id=?"),
        {value.chapter_id});
    if (!last.next()) return std::nullopt;
    value.event_order = last.value(0).toLongLong();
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
        if (!validEffect(parent.project_id, effect.effect_type, effect.target_id,
                         effect.payload_json.isEmpty() ? QStringLiteral("{}")
                                                        : effect.payload_json)) return false;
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
        "JOIN volumes v ON v.id=c.volume_id "
        "WHERE e.project_id=? AND e.is_archive=0 "
        "ORDER BY v.sort_order,c.sort_order,e.event_order,e.created_at_ms,e.id"), {project_id});
    const auto rows = moyu_generated::mapping::mapAll(query, moyu_generated::mapping::storyEventFromRecord);
    QVector<EventWithEffects> result;
    result.reserve(rows.size());
    for (const StoryEvent &row : rows)
        result.append(EventWithEffects{row, effects(row.id)});
    return result;
}

bool TimelineRepository::reorderEvents(const QString &chapter_id, const QStringList &event_ids)
{
    auto query = m_connection.query(QStringLiteral(
        "SELECT id FROM story_events WHERE chapter_id=? AND is_archive=0"), {chapter_id});
    if (!query.isActive()) return false;
    QSet<QString> expected;
    while (query.next()) expected.insert(query.value(0).toString());
    if (expected.size() != event_ids.size()) return false;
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
