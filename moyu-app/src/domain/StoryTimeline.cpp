#include "StoryTimeline.h"

#include <QJsonDocument>
#include <QJsonObject>
#include <QSet>

namespace {
QVariantList effects(const QVariantMap &event)
{
    return event.value(QStringLiteral("effects")).toList();
}

QString text(const QVariantMap &row, const char *key)
{
    return row.value(QString::fromLatin1(key)).toString();
}
}

QVariantMap StoryTimeline::source(const QVariantMap &event)
{
    return {{QStringLiteral("id"), event.value(QStringLiteral("id"))},
            {QStringLiteral("chapterId"), event.value(QStringLiteral("chapter_id"))},
            {QStringLiteral("title"), event.value(QStringLiteral("title"))}};
}

int StoryTimeline::eventLimit(const QVariantList &events, const QVariantMap &point)
{
    const QString chapterId = text(point, "chapterId");
    if (chapterId == QStringLiteral("__start__"))
        return -1;
    if (chapterId.isEmpty() || chapterId == QStringLiteral("__latest__"))
        return events.size() - 1;
    if (!point.contains(QStringLiteral("order")))
        return events.size() - 1;
    for (int index = 0; index < events.size(); ++index) {
        const QVariantMap event = events.at(index).toMap();
        if (text(event, "chapter_id") == chapterId
            && event.value(QStringLiteral("event_order")).toDouble()
                   == point.value(QStringLiteral("order")).toDouble())
            return index - (text(point, "side") == QStringLiteral("before") ? 1 : 0);
    }
    return events.size() - 1;
}

QVariantMap StoryTimeline::initialCharacter(const QVariantMap &persona)
{
    if (text(persona, "id").isEmpty())
        return {};
    const QJsonDocument knowledge = QJsonDocument::fromJson(
        text(persona, "initial_knowledge_json").toUtf8());
    return {{QStringLiteral("displayName"),
             text(persona, "initial_display_name").isEmpty()
                 ? text(persona, "name") : text(persona, "initial_display_name")},
            {QStringLiteral("stage"), text(persona, "initial_stage")},
            {QStringLiteral("state"), text(persona, "initial_state")},
            {QStringLiteral("identity"), text(persona, "identity_text")},
            {QStringLiteral("appearance"), text(persona, "appearance")},
            {QStringLiteral("physique"), text(persona, "physique")},
            {QStringLiteral("personality"), text(persona, "personality")},
            {QStringLiteral("habits"), text(persona, "habits")},
            {QStringLiteral("speech"), text(persona, "speech")},
            {QStringLiteral("background"), text(persona, "background")},
            {QStringLiteral("ability"), text(persona, "ability")},
            {QStringLiteral("readerKnowledge"), text(persona, "initial_reader_knowledge")},
            {QStringLiteral("disguise"), persona.value(QStringLiteral("initial_disguise")).toBool()},
            {QStringLiteral("lifeStatus"), QStringLiteral("alive")},
            {QStringLiteral("knowledgeByChar"), knowledge.isObject()
                 ? knowledge.object().toVariantMap() : QVariantMap{}},
            {QStringLiteral("items"), QVariantList{}},
            {QStringLiteral("capabilityCatalog"), QVariantList{}},
            {QStringLiteral("abilityStates"), QVariantMap{}},
            {QStringLiteral("sources"), QVariantMap{}}};
}

QVariantMap StoryTimeline::applyCharacter(QVariantMap state, const QString &id,
                                           const QVariantMap &event)
{
    static const QSet<QString> protectedKeys = {
        QStringLiteral("sources"), QStringLiteral("knowledgeByChar"),
        QStringLiteral("items"), QStringLiteral("capabilityCatalog"),
        QStringLiteral("abilityStates")};
    for (const QVariant &value : effects(event)) {
        const QVariantMap effect = value.toMap();
        if (text(effect, "targetId") != id)
            continue;
        const QString type = text(effect, "type");
        if (type == QStringLiteral("character")) {
            QVariantMap fields;
            if (effect.contains(QStringLiteral("fields")))
                fields = effect.value(QStringLiteral("fields")).toMap();
            else
                fields.insert(text(effect, "field"), effect.value(QStringLiteral("value")));
            for (auto it = fields.cbegin(); it != fields.cend(); ++it) {
                if (!state.contains(it.key()) || protectedKeys.contains(it.key()))
                    continue;
                state.insert(it.key(), it.value());
                QVariantMap sources = state.value(QStringLiteral("sources")).toMap();
                sources.insert(it.key(), source(event));
                state.insert(QStringLiteral("sources"), sources);
            }
        } else if (type == QStringLiteral("knowledge")) {
            const QString observerId = text(effect, "observerId");
            if (observerId == QStringLiteral("reader")) {
                state.insert(QStringLiteral("readerKnowledge"), effect.value(QStringLiteral("value")));
                QVariantMap sources = state.value(QStringLiteral("sources")).toMap();
                sources.insert(QStringLiteral("readerKnowledge"), source(event));
                state.insert(QStringLiteral("sources"), sources);
            } else if (!observerId.isEmpty()) {
                QVariantMap knowledge = state.value(QStringLiteral("knowledgeByChar")).toMap();
                knowledge.insert(observerId, effect.value(QStringLiteral("value")));
                state.insert(QStringLiteral("knowledgeByChar"), knowledge);
            }
        } else if (type == QStringLiteral("death")) {
            state.insert(QStringLiteral("lifeStatus"), QStringLiteral("deceased"));
            QVariantMap sources = state.value(QStringLiteral("sources")).toMap();
            sources.insert(QStringLiteral("lifeStatus"), source(event));
            state.insert(QStringLiteral("sources"), sources);
        }
    }
    return state;
}

QVariantMap StoryTimeline::characterState(const QVariantMap &persona,
                                           const QVariantList &events,
                                           const QVariantMap &point) const
{
    QVariantMap state = initialCharacter(persona);
    if (text(persona, "id").isEmpty())
        return state;
    const int limit = eventLimit(events, point);
    for (int index = 0; index <= limit; ++index)
        state = applyCharacter(state, text(persona, "id"), events.at(index).toMap());
    return state;
}

QVariantMap StoryTimeline::characterProgression(const QVariantMap &persona,
                                                 const QVariantList &events,
                                                 const QVariantList &relations) const
{
    QVariantMap state = initialCharacter(persona);
    const QVariantMap startState = state;
    QVariantList nodes;
    const QString id = text(persona, "id");
    if (id.isEmpty())
        return {{QStringLiteral("events"), nodes}, {QStringLiteral("startState"), state},
                {QStringLiteral("latestState"), state}};
    for (const QVariant &value : events) {
        QVariantMap event = value.toMap();
        bool relevant = false;
        for (const QVariant &effectValue : effects(event)) {
            const QVariantMap effect = effectValue.toMap();
            const QString type = text(effect, "type");
            if (text(effect, "targetId") == id
                && (type == QStringLiteral("character") || type == QStringLiteral("knowledge")
                    || type == QStringLiteral("death"))) {
                relevant = true;
                break;
            }
            if (type != QStringLiteral("relation"))
                continue;
            for (const QVariant &relationValue : relations) {
                const QVariantMap relation = relationValue.toMap();
                if (text(relation, "id") != text(effect, "targetId"))
                    continue;
                relevant = (text(relation, "from_kind") == QStringLiteral("character")
                            && text(relation, "from_id") == id)
                    || (text(relation, "to_kind") == QStringLiteral("character")
                        && text(relation, "to_id") == id);
                if (relevant)
                    break;
            }
            if (relevant)
                break;
        }
        if (!relevant)
            continue;
        event.insert(QStringLiteral("beforeState"), state);
        state = applyCharacter(state, id, event);
        event.insert(QStringLiteral("afterState"), state);
        nodes.append(event);
    }
    return {{QStringLiteral("events"), nodes}, {QStringLiteral("startState"), startState},
            {QStringLiteral("latestState"), state}};
}

QVariantMap StoryTimeline::loreState(const QVariantMap &lore, const QVariantList &events,
                                      const QVariantMap &point) const
{
    if (text(lore, "id").isEmpty())
        return {};
    QVariantMap state{{QStringLiteral("state"), text(lore, "initial_state")},
                      {QStringLiteral("desc"), text(lore, "description")},
                      {QStringLiteral("rule"), text(lore, "rule_text")},
                      {QStringLiteral("limits"), text(lore, "limits_text")},
                      {QStringLiteral("sources"), QVariantMap{}}};
    static const QSet<QString> allowed = {QStringLiteral("state"), QStringLiteral("desc"),
                                           QStringLiteral("rule"), QStringLiteral("limits")};
    const int limit = eventLimit(events, point);
    for (int index = 0; index <= limit; ++index) {
        const QVariantMap event = events.at(index).toMap();
        for (const QVariant &value : effects(event)) {
            const QVariantMap effect = value.toMap();
            const QString field = text(effect, "field");
            if (text(effect, "type") != QStringLiteral("lore")
                || text(effect, "targetId") != text(lore, "id") || !allowed.contains(field))
                continue;
            state.insert(field, effect.value(QStringLiteral("value")));
            QVariantMap sources = state.value(QStringLiteral("sources")).toMap();
            sources.insert(field, source(event));
            state.insert(QStringLiteral("sources"), sources);
        }
    }
    return state;
}

QVariantMap StoryTimeline::relationState(const QVariantMap &relation,
                                          const QVariantList &events,
                                          const QVariantMap &point) const
{
    if (text(relation, "id").isEmpty())
        return {};
    const bool initiallyActive = relation.value(QStringLiteral("initial_active")).toBool();
    QVariantMap state{{QStringLiteral("active"), initiallyActive},
                      {QStringLiteral("state"), initiallyActive ? text(relation, "label") : QString{}},
                      {QStringLiteral("note"), text(relation, "note")},
                      {QStringLiteral("lastNode"), QVariant{}}};
    const int limit = eventLimit(events, point);
    for (int index = 0; index <= limit; ++index) {
        const QVariantMap event = events.at(index).toMap();
        for (const QVariant &value : effects(event)) {
            const QVariantMap effect = value.toMap();
            if (text(effect, "type") != QStringLiteral("relation")
                || text(effect, "targetId") != text(relation, "id"))
                continue;
            const bool ended = text(effect, "operation") == QStringLiteral("end");
            const QString nextState = text(effect, "state");
            const QString nextNote = text(effect, "note");
            state = {{QStringLiteral("active"), !ended},
                     {QStringLiteral("state"), ended ? QVariant(QString{}) :
                          (nextState.isEmpty() ? state.value(QStringLiteral("state")) : QVariant(nextState))},
                     {QStringLiteral("note"), nextNote.isEmpty() ? text(relation, "note") : nextNote},
                     {QStringLiteral("lastNode"), source(event)}};
        }
    }
    return state;
}
