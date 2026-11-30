#include "storytimeline.h"

#include <QHash>
#include <QSet>
#include <QStringList>
#include <QUuid>
#include <algorithm>
#include <limits>
#include <tuple>

namespace {
constexpr int end = std::numeric_limits<int>::max();
using Key = std::tuple<int, int, int, int>;

QVariantMap byId(const QVector<QVariantMap> &rows, const QString &id)
{
    for (const QVariantMap &row : rows)
        if (row.value("id").toString() == id) return row;
    return {};
}

int indexOf(const QVariantList &rows, const QString &id)
{
    for (int i = 0; i < rows.size(); ++i)
        if (rows.at(i).toMap().value("id").toString() == id) return i;
    return -1;
}

Key keyFor(const StoryTimeline::Data &data, const QVariantMap &position, bool event)
{
    const QString chapterId = position.value("chapterId").toString();
    if (chapterId == QLatin1String("__start__")) return {-1, -1, -1, -1};
    if (chapterId.isEmpty() || chapterId == QLatin1String("__latest__"))
        return {end, end, end, end};
    int chapterIndex = -1;
    QVariantMap chapter;
    for (int i = 0; i < data.chapters.size(); ++i) {
        if (data.chapters.at(i).value("id").toString() == chapterId) {
            chapterIndex = i;
            chapter = data.chapters.at(i);
            break;
        }
    }
    if (chapterIndex < 0) return {end, end, end, end};
    const QString sceneId = position.value("sceneId").toString();
    const QVariantList scenes = chapter.value("scenes").toList();
    const int sceneIndex = sceneId.isEmpty() ? -1 : indexOf(scenes, sceneId);
    if (sceneIndex < 0) {
        return {chapterIndex, end, end,
                position.contains("order") ? position.value("order").toInt() : end};
    }
    const QVariantMap scene = scenes.at(sceneIndex).toMap();
    const QString beatId = position.value("beatId").toString();
    const int beatIndex = beatId.isEmpty() ? -1 : indexOf(scene.value("beats").toList(), beatId);
    const bool before = !event && position.value("side").toString() == QLatin1String("before");
    const int beat = beatIndex >= 0 ? beatIndex : before && !position.contains("order") ? -1 : end;
    const int order = position.contains("order") ? position.value("order").toInt()
                                               : before && beatIndex >= 0 ? -1 : end;
    return {chapterIndex, sceneIndex, beat, order};
}

QVariantMap source(const QVariantMap &event)
{
    return {{"id", event.value("id")}, {"title", event.value("title")},
            {"chapterId", event.value("chapterId")}, {"sceneId", event.value("sceneId")},
            {"beatId", event.value("beatId")}, {"order", event.value("order")}};
}

QString stringValue(const QVariant &value)
{
    if (value.typeId() == QMetaType::Bool) return value.toBool() ? QStringLiteral("是") : QStringLiteral("否");
    const QString result = value.toString();
    return result.isEmpty() ? QStringLiteral("未设置") : result;
}

QVariantMap failure(const QString &message) { return {{"valid", false}, {"error", message}}; }

QString labelFor(const StoryTimeline::Data &data, const QString &type, const QString &id)
{
    const QVariantMap row = byId(type == QLatin1String("lore") ? data.lore : data.characters, id);
    return row.value("title", QStringLiteral("对象")).toString();
}

struct CharacterProgress {
    QString id;
    QVariantMap state;
    QVariantMap knowledge;
    QVariantMap abilities;
    QVariantMap sources;
    QVector<QVariantMap> items;
    QHash<QString, int> itemIndex;

    CharacterProgress(const StoryTimeline::Data &data, const QString &characterId)
        : id(characterId), state(byId(data.characters, characterId))
    {
        if (state.isEmpty()) return;
        const auto startText = [this](const char *field, const QVariant &fallback) -> QVariant {
            const QVariant value = state.value(QLatin1String(field));
            return value.toString().isEmpty() ? fallback : value;
        };
        state.insert("displayName", startText("initialDisplayName", state.value("title")));
        state.insert("stage", startText("initialStage", QStringLiteral("初始阶段")));
        state.insert("state", startText("initialState", QStringLiteral("初始状态")));
        state.insert("readerKnowledge", startText("initialReaderKnowledge", QStringLiteral("未设置")));
        state.insert("disguise", state.value("initialDisguise", false));
        state.insert("lifeStatus", QStringLiteral("alive"));
        knowledge = state.value("initialKnowledge").toMap();
        for (const QVariant &value : state.value("capabilityCatalog").toList()) {
            const QVariantMap capability = value.toMap();
            abilities.insert(capability.value("id").toString(), capability.value("initialUnlocked").toBool());
        }
        for (const QVariantMap &entry : data.items) {
            QVariantMap itemState = entry;
            itemState.insert("ownerId", entry.value("initialHeld").toBool()
                                            ? entry.value("initialOwnerId") : QVariant(QString()));
            itemState.insert("status", entry.value("initialHeld").toBool()
                                           ? QStringLiteral("持有中") : QStringLiteral("尚未获得"));
            itemIndex.insert(entry.value("id").toString(), items.size());
            items.append(itemState);
        }
    }

    void apply(const QVariantMap &event)
    {
        if (state.isEmpty()) return;
        for (const QVariant &effectValue : event.value("effects").toList()) {
            const QVariantMap effect = effectValue.toMap();
            const QString type = effect.value("type").toString();
            if (type == QLatin1String("character") && effect.value("charId").toString() == id) {
                QVariantMap fields = effect.value("fields").toMap();
                if (effect.contains("field")) fields.insert(effect.value("field").toString(), effect.value("value"));
                for (const QString &field : {"stage", "state", "disguise", "readerKnowledge"})
                    if (effect.contains(field)) fields.insert(field, effect.value(field));
                for (auto it = fields.cbegin(); it != fields.cend(); ++it) {
                    state.insert(it.key(), it.value());
                    sources.insert(it.key(), source(event));
                }
                const QVariantMap changes = effect.value("knowledgeChanges").toMap();
                for (auto it = changes.cbegin(); it != changes.cend(); ++it) {
                    knowledge.insert(it.key(), it.value());
                    sources.insert("knowledge:" + it.key(), source(event));
                }
                state.insert("lastNode", source(event));
            } else if (type == QLatin1String("knowledge") && effect.value("subjectId").toString() == id) {
                const QString observer = effect.value("observerId").toString();
                if (observer == QLatin1String("reader")) state.insert("readerKnowledge", effect.value("value"));
                else knowledge.insert(observer, effect.value("value"));
                sources.insert(observer == QLatin1String("reader") ? QStringLiteral("readerKnowledge") : "knowledge:" + observer, source(event));
                state.insert("lastNode", source(event));
            } else if (type == QLatin1String("capability") && effect.value("charId").toString() == id) {
                const QString capabilityId = effect.value("capabilityId").toString();
                abilities.insert(capabilityId, effect.value("operation").toString() == QLatin1String("unlock"));
                sources.insert("capability:" + capabilityId, source(event));
                state.insert("lastNode", source(event));
            } else if (type == QLatin1String("death") && effect.value("charId").toString() == id) {
                state.insert("lifeStatus", QStringLiteral("deceased"));
                state.insert("state", effect.value("state", QStringLiteral("已故")));
                sources.insert("lifeStatus", source(event));
                sources.insert("state", source(event));
                state.insert("lastNode", source(event));
            } else if (type == QLatin1String("item")) {
                const auto index = itemIndex.constFind(effect.value("itemId").toString());
                if (index == itemIndex.cend()) continue;
                QVariantMap &itemState = items[index.value()];
                const QString operation = effect.value("operation").toString();
                if (operation == QLatin1String("gain") || operation == QLatin1String("transfer")) {
                    itemState.insert("ownerId", effect.value("toCharId"));
                    itemState.insert("status", QStringLiteral("持有中"));
                } else if (operation == QLatin1String("lose") || operation == QLatin1String("destroy")) {
                    itemState.insert("ownerId", QString());
                    itemState.insert("status", operation == QLatin1String("lose")
                                                   ? QStringLiteral("遗失") : QStringLiteral("损毁"));
                }
                itemState.insert("lastNode", source(event));
            }
        }
    }

    QVariantMap snapshot() const
    {
        if (state.isEmpty()) return {};
        QVariantMap result = state;
        QVariantList held;
        for (const QVariantMap &itemState : items)
            if (itemState.value("ownerId").toString() == id) held.append(itemState);
        result.insert("items", held);
        result.insert("abilityStates", abilities);
        result.insert("knowledgeByChar", knowledge);
        result.insert("sources", sources);
        return result;
    }
};
}

QVariantList StoryTimeline::orderedEvents(const Data &data, const QVariantMap &point)
{
    struct Entry { QVariantMap event; Key key; int sequence; };
    QVector<Entry> entries;
    int sequence = 0;
    for (const QVariantMap &chapter : data.chapters) {
        for (const QVariant &value : chapter.value("events").toList()) {
            QVariantMap event = value.toMap();
            if (event.value("status", QStringLiteral("confirmed")).toString() != QLatin1String("confirmed"))
                continue;
            event.insert("chapterId", chapter.value("id"));
            const Key key = keyFor(data, event, true);
            const Key limit = keyFor(data, point, false);
            if (key < limit || (key == limit && point.value("side").toString() != QLatin1String("before")))
                entries.append({event, key, sequence});
            ++sequence;
        }
    }
    std::stable_sort(entries.begin(), entries.end(), [](const Entry &a, const Entry &b) {
        return a.key < b.key || (a.key == b.key && a.sequence < b.sequence);
    });
    QVariantList result;
    for (const Entry &entry : std::as_const(entries)) result.append(entry.event);
    return result;
}

QVariantMap StoryTimeline::item(const Data &data, const QString &id, const QVariantMap &point)
{
    QVariantMap out = byId(data.items, id);
    if (out.isEmpty()) return out;
    out.insert("ownerId", out.value("initialHeld").toBool() ? out.value("initialOwnerId") : QString());
    out.insert("status", out.value("initialHeld").toBool() ? QStringLiteral("持有中") : QStringLiteral("尚未获得"));
    for (const QVariant &value : orderedEvents(data, point)) {
        const QVariantMap event = value.toMap();
        for (const QVariant &effectValue : event.value("effects").toList()) {
            const QVariantMap effect = effectValue.toMap();
            if (effect.value("type").toString() != QLatin1String("item") || effect.value("itemId").toString() != id) continue;
            const QString op = effect.value("operation").toString();
            if (op == QLatin1String("gain") || op == QLatin1String("transfer")) {
                out.insert("ownerId", effect.value("toCharId"));
                out.insert("status", QStringLiteral("持有中"));
            } else if (op == QLatin1String("lose") || op == QLatin1String("destroy")) {
                out.insert("ownerId", QString());
                out.insert("status", op == QLatin1String("lose") ? QStringLiteral("遗失") : QStringLiteral("损毁"));
            }
            out.insert("lastNode", source(event));
        }
    }
    return out;
}

QVariantMap StoryTimeline::character(const Data &data, const QString &id, const QVariantMap &point)
{
    CharacterProgress progress(data, id);
    if (progress.state.isEmpty()) return {};
    for (const QVariant &value : orderedEvents(data, point)) {
        progress.apply(value.toMap());
    }
    return progress.snapshot();
}

QVariantMap StoryTimeline::characterProgression(const Data &data, const QString &id)
{
    CharacterProgress progress(data, id);
    const QVariantMap startState = progress.snapshot();
    const QVariantList ordered = orderedEvents(data, {{"chapterId", "__latest__"}});
    QVariantList events;
    for (int first = 0; first < ordered.size();) {
        const Key groupKey = keyFor(data, ordered.at(first).toMap(), true);
        const QVariantMap beforeState = progress.snapshot();
        int next = first;
        while (next < ordered.size() && keyFor(data, ordered.at(next).toMap(), true) == groupKey) {
            progress.apply(ordered.at(next).toMap());
            ++next;
        }
        const QVariantMap afterState = progress.snapshot();
        for (int index = first; index < next; ++index) {
            QVariantMap event = ordered.at(index).toMap();
            if (!affects(data, event, "character", id)) continue;
            const QVariantMap chapter = byId(data.chapters, event.value("chapterId").toString());
            event.insert("chapterTitle", chapter.value("title"));
            event.insert("chapterNumber", chapter.value("number"));
            event.insert("beforeState", beforeState);
            event.insert("afterState", afterState);
            events.append(event);
        }
        first = next;
    }
    return {{"events", events}, {"startState", startState}, {"latestState", progress.snapshot()}};
}

QVariantMap StoryTimeline::lore(const Data &data, const QString &id, const QVariantMap &point)
{
    QVariantMap out = byId(data.lore, id);
    if (out.isEmpty()) return out;
    out.insert("state", out.value("initialState").toString().isEmpty()
                            ? QVariant(QStringLiteral("未记录")) : out.value("initialState"));
    out.insert("desc", out.value("body"));
    QVariantMap sources;
    for (const QVariant &value : orderedEvents(data, point)) {
        const QVariantMap event = value.toMap();
        for (const QVariant &effectValue : event.value("effects").toList()) {
            const QVariantMap effect = effectValue.toMap();
            if (effect.value("type").toString() != QLatin1String("lore") || effect.value("loreId").toString() != id) continue;
            const QString field = effect.value("field").toString();
            out.insert(field, effect.value("value"));
            sources.insert(field, source(event));
            out.insert("lastNode", source(event));
        }
    }
    out.insert("sources", sources);
    return out;
}

QVariantMap StoryTimeline::relation(const Data &data, const QString &id, const QVariantMap &point)
{
    const QVariantMap definition = byId(data.relations, id);
    if (definition.isEmpty()) return {};
    QVariantMap out = {{"id", id}, {"active", definition.value("initialActive", true).toBool()},
                       {"state", definition.value("initialActive", true).toBool()
                                     ? QStringLiteral("尚未记录变化") : QStringLiteral("尚未建立")},
                       {"note", definition.value("note")}};
    for (const QVariant &value : orderedEvents(data, point)) {
        const QVariantMap event = value.toMap();
        for (const QVariant &effectValue : event.value("effects").toList()) {
            const QVariantMap effect = effectValue.toMap();
            if (effect.value("type").toString() != QLatin1String("relation") || effect.value("relationId").toString() != id) continue;
            const QString operation = effect.value("operation").toString();
            if (operation == QLatin1String("start")) out.insert("active", true);
            if (operation == QLatin1String("end")) out.insert("active", false);
            out.insert("state", effect.value("state", out.value("active").toBool()
                                                   ? QStringLiteral("已建立") : QStringLiteral("已结束")));
            if (!effect.value("note").toString().isEmpty()) out.insert("note", effect.value("note"));
            out.insert("lastNode", source(event));
        }
    }
    return out;
}

bool StoryTimeline::affects(const Data &data, const QVariantMap &event,
                            const QString &type, const QString &id)
{
    for (const QVariant &value : event.value("effects").toList()) {
        const QVariantMap effect = value.toMap();
        const QString effectType = effect.value("type").toString();
        if (type == QLatin1String("lore")) {
            if (effectType == type && effect.value("loreId").toString() == id) return true;
            if (effectType == QLatin1String("relation")) {
                const QVariantMap relation = byId(data.relations, effect.value("relationId").toString());
                if ((relation.value("fromType").toString() == type && relation.value("from").toString() == id)
                    || (relation.value("toType").toString() == type && relation.value("to").toString() == id)) return true;
            }
        }
        if (type == QLatin1String("relation") && effectType == type
            && (id.isEmpty() || effect.value("relationId").toString() == id)) return true;
        if (type == QLatin1String("character")) {
            if ((effectType == QLatin1String("character") || effectType == QLatin1String("death") || effectType == QLatin1String("capability"))
                && effect.value("charId").toString() == id) return true;
            if (effectType == QLatin1String("knowledge") && (effect.value("subjectId").toString() == id || effect.value("observerId").toString() == id)) return true;
            if (effectType == QLatin1String("item") && (effect.value("fromCharId").toString() == id || effect.value("toCharId").toString() == id)) return true;
            if (effectType == QLatin1String("relation")) {
                const QVariantMap relation = byId(data.relations, effect.value("relationId").toString());
                if ((relation.value("fromType", QStringLiteral("character")).toString() == type && relation.value("from").toString() == id)
                    || (relation.value("toType", QStringLiteral("character")).toString() == type && relation.value("to").toString() == id)) return true;
            }
        }
    }
    return false;
}

QVariantMap StoryTimeline::preview(const Data &data, const QString &chapterId, const QVariantMap &draft)
{
    const QVariantMap chapter = byId(data.chapters, chapterId);
    if (chapter.isEmpty()) return failure(QStringLiteral("请选择有效章节"));
    const QString title = draft.value("title").toString().trimmed();
    if (title.isEmpty()) return failure(QStringLiteral("先给剧情事件命名"));
    const QString sceneId = draft.value("sceneId").toString();
    const QString beatId = draft.value("beatId").toString();
    const QVariantList scenes = chapter.value("scenes").toList();
    const int sceneIndex = sceneId.isEmpty() ? -1 : indexOf(scenes, sceneId);
    if (!sceneId.isEmpty() && sceneIndex < 0) return failure(QStringLiteral("锚点场景已不存在"));
    if (!beatId.isEmpty() && (sceneIndex < 0 || indexOf(scenes.at(sceneIndex).toMap().value("beats").toList(), beatId) < 0))
        return failure(QStringLiteral("锚点节拍已不存在"));
    const QVariantList rawEffects = draft.value("effects").toList();
    if (rawEffects.isEmpty()) return failure(QStringLiteral("至少添加一项实际影响"));
    int order = 1;
    for (const QVariant &value : chapter.value("events").toList()) {
        const QVariantMap event = value.toMap();
        if (event.value("sceneId").toString() == sceneId && event.value("beatId").toString() == beatId)
            order = std::max(order, event.value("order").toInt() + 1);
    }
    const QVariantMap before = {{"chapterId", chapterId}, {"sceneId", sceneId},
                                {"beatId", beatId}, {"order", order}, {"side", "before"}};
    QHash<QString, QVariantMap> characterStates, loreStates, relationStates, itemStates;
    QSet<QString> used;
    QVariantList effects, changes;
    for (const QVariant &value : rawEffects) {
        const QVariantMap effect = value.toMap();
        const QString type = effect.value("type").toString();
        QString targetId, field, label;
        QVariant previous, next, previousNote, nextNote;
        QVariantMap normalized = effect;
        if (type == QLatin1String("character")) {
            targetId = effect.value("charId").toString();
            field = effect.value("field").toString();
            if (byId(data.characters, targetId).isEmpty()) return failure(QStringLiteral("请选择有效人物"));
            static const QSet<QString> fields = {"displayName", "stage", "state", "identity", "appearance", "physique", "personality", "habits", "speech", "background", "ability", "tags", "disguise"};
            if (!fields.contains(field)) return failure(QStringLiteral("请选择有效人物字段"));
            if (!characterStates.contains(targetId)) characterStates.insert(targetId, character(data, targetId, before));
            previous = characterStates.value(targetId).value(field);
            next = field == QLatin1String("disguise") ? QVariant(effect.value("value").toBool())
                                                       : QVariant(effect.value("value").toString().trimmed());
            if (field != QLatin1String("disguise") && next.toString().isEmpty()) return failure(QStringLiteral("请填写人物字段的新值"));
            characterStates[targetId].insert(field, next);
            label = labelFor(data, type, targetId) + QStringLiteral(" · ") + field;
            normalized = {{"type", type}, {"charId", targetId}, {"field", field}, {"value", next}};
        } else if (type == QLatin1String("lore")) {
            targetId = effect.value("loreId").toString();
            field = effect.value("field").toString();
            if (byId(data.lore, targetId).isEmpty()) return failure(QStringLiteral("请选择有效世界设定"));
            if (!QSet<QString>{"state", "desc", "rule", "limits"}.contains(field)) return failure(QStringLiteral("请选择有效设定字段"));
            if (!loreStates.contains(targetId)) loreStates.insert(targetId, lore(data, targetId, before));
            previous = loreStates.value(targetId).value(field);
            next = effect.value("value").toString().trimmed();
            if (next.toString().isEmpty()) return failure(QStringLiteral("请填写设定字段的新值"));
            loreStates[targetId].insert(field, next);
            label = labelFor(data, type, targetId) + QStringLiteral(" · ") + field;
            normalized = {{"type", type}, {"loreId", targetId}, {"field", field}, {"value", next}};
        } else if (type == QLatin1String("knowledge")) {
            targetId = effect.value("subjectId").toString();
            field = effect.value("observerId").toString();
            if (byId(data.characters, targetId).isEmpty() || (field != QLatin1String("reader") && byId(data.characters, field).isEmpty()) || field == targetId)
                return failure(QStringLiteral("请选择有效认知对象和知情者"));
            if (!characterStates.contains(targetId)) characterStates.insert(targetId, character(data, targetId, before));
            QVariantMap state = characterStates.value(targetId);
            previous = field == QLatin1String("reader") ? state.value("readerKnowledge") : state.value("knowledgeByChar").toMap().value(field);
            next = effect.value("value").toString().trimmed();
            if (next.toString().isEmpty()) return failure(QStringLiteral("请选择认知状态"));
            if (field == QLatin1String("reader")) state.insert("readerKnowledge", next);
            else {
                QVariantMap knowledge = state.value("knowledgeByChar").toMap();
                knowledge.insert(field, next);
                state.insert("knowledgeByChar", knowledge);
            }
            characterStates.insert(targetId, state);
            label = (field == QLatin1String("reader") ? QStringLiteral("读者") : labelFor(data, "character", field))
                    + QStringLiteral("对") + labelFor(data, "character", targetId) + QStringLiteral("的认知");
            normalized = {{"type", type}, {"subjectId", targetId}, {"observerId", field}, {"value", next}};
        } else if (type == QLatin1String("relation")) {
            targetId = effect.value("relationId").toString();
            const QVariantMap definition = byId(data.relations, targetId);
            if (definition.isEmpty()) return failure(QStringLiteral("请选择有效关系类型"));
            if (!relationStates.contains(targetId)) relationStates.insert(targetId, relation(data, targetId, before));
            QVariantMap state = relationStates.value(targetId);
            const QString operation = effect.value("operation").toString();
            const bool active = state.value("active").toBool();
            if (operation == QLatin1String("start") && active) return failure(QStringLiteral("这条关系在此位置已经建立"));
            if ((operation == QLatin1String("change") || operation == QLatin1String("end")) && !active) return failure(QStringLiteral("这条关系在此位置尚未建立"));
            if (!QSet<QString>{"start", "change", "end"}.contains(operation)) return failure(QStringLiteral("请选择有效关系变化"));
            previous = active ? state.value("state") : QVariant(QStringLiteral("尚未建立"));
            next = operation == QLatin1String("end") ? QVariant(QStringLiteral("已结束")) : QVariant(effect.value("state").toString().trimmed());
            if (operation == QLatin1String("change") && next.toString().isEmpty()) return failure(QStringLiteral("请填写关系新状态"));
            if (operation == QLatin1String("start") && next.toString().isEmpty()) next = QStringLiteral("已建立");
            previousNote = state.value("note");
            nextNote = effect.value("note").toString().trimmed();
            state.insert("active", operation != QLatin1String("end"));
            state.insert("state", next);
            if (!nextNote.toString().isEmpty()) state.insert("note", nextNote);
            relationStates.insert(targetId, state);
            label = QStringLiteral("关系 · ") + definition.value("label").toString();
            normalized = {{"type", type}, {"relationId", targetId}, {"operation", operation}, {"state", next}};
            if (!nextNote.toString().isEmpty()) normalized.insert("note", nextNote);
        } else if (type == QLatin1String("item")) {
            targetId = effect.value("itemId").toString();
            const QVariantMap definition = byId(data.items, targetId);
            if (definition.isEmpty()) return failure(QStringLiteral("请选择有效重要道具"));
            if (!itemStates.contains(targetId)) itemStates.insert(targetId, item(data, targetId, before));
            QVariantMap state = itemStates.value(targetId);
            const QString operation = effect.value("operation").toString();
            const QString owner = state.value("ownerId").toString();
            const QString recipient = effect.value("toCharId").toString();
            if (state.value("status").toString() == QStringLiteral("损毁")) return failure(QStringLiteral("已损毁道具不能再变化"));
            if (operation == QLatin1String("gain") && (!owner.isEmpty() || byId(data.characters, recipient).isEmpty())) return failure(QStringLiteral("获得道具需要无人持有且接收人物有效"));
            if (operation == QLatin1String("transfer") && (owner.isEmpty() || owner == recipient || byId(data.characters, recipient).isEmpty())) return failure(QStringLiteral("转交需要不同的有效接收人物"));
            if ((operation == QLatin1String("lose") || operation == QLatin1String("destroy")) && owner.isEmpty()) return failure(QStringLiteral("此位置道具无人持有"));
            if (!QSet<QString>{"gain", "transfer", "lose", "destroy"}.contains(operation)) return failure(QStringLiteral("请选择有效道具变化"));
            previous = owner.isEmpty() ? state.value("status") : QVariant(labelFor(data, "character", owner));
            const QString newOwner = operation == QLatin1String("gain") || operation == QLatin1String("transfer") ? recipient : QString();
            next = newOwner.isEmpty() ? QVariant(operation == QLatin1String("destroy") ? QStringLiteral("损毁") : QStringLiteral("遗失"))
                                      : QVariant(labelFor(data, "character", newOwner));
            state.insert("ownerId", newOwner);
            state.insert("status", newOwner.isEmpty() ? next : QVariant(QStringLiteral("持有中")));
            itemStates.insert(targetId, state);
            label = QStringLiteral("道具 · ") + definition.value("name").toString();
            normalized = {{"type", type}, {"itemId", targetId}, {"operation", operation},
                          {"fromCharId", owner}, {"toCharId", newOwner}};
        } else if (type == QLatin1String("capability")) {
            targetId = effect.value("charId").toString();
            const QVariantMap definition = byId(data.characters, targetId);
            const QString capabilityId = effect.value("capabilityId").toString();
            QVariantMap capability;
            for (const QVariant &value : definition.value("capabilityCatalog").toList())
                if (value.toMap().value("id").toString() == capabilityId) capability = value.toMap();
            if (capability.isEmpty()) return failure(QStringLiteral("请先在人物卡建立能力目录"));
            if (!characterStates.contains(targetId)) characterStates.insert(targetId, character(data, targetId, before));
            QVariantMap state = characterStates.value(targetId);
            QVariantMap abilityStates = state.value("abilityStates").toMap();
            const QString operation = effect.value("operation").toString();
            if (operation != QLatin1String("unlock") && operation != QLatin1String("lock")) return failure(QStringLiteral("请选择能力变化"));
            previous = abilityStates.value(capabilityId).toBool();
            next = operation == QLatin1String("unlock");
            abilityStates.insert(capabilityId, next);
            state.insert("abilityStates", abilityStates);
            characterStates.insert(targetId, state);
            field = capabilityId;
            label = labelFor(data, "character", targetId) + QStringLiteral(" · ") + capability.value("name").toString();
            normalized = {{"type", type}, {"charId", targetId}, {"capabilityId", capabilityId}, {"operation", operation}};
        } else if (type == QLatin1String("death")) {
            targetId = effect.value("charId").toString();
            if (byId(data.characters, targetId).isEmpty()) return failure(QStringLiteral("请选择有效人物"));
            if (!characterStates.contains(targetId)) characterStates.insert(targetId, character(data, targetId, before));
            previous = characterStates.value(targetId).value("lifeStatus");
            next = QStringLiteral("deceased");
            characterStates[targetId].insert("lifeStatus", next);
            label = labelFor(data, "character", targetId) + QStringLiteral(" · 生命状态");
            normalized = {{"type", type}, {"charId", targetId}, {"state", QStringLiteral("已故")}};
        } else return failure(QStringLiteral("未知的事件影响类型"));
        const QString duplicateKey = type + ':' + targetId + ':' + field;
        if (used.contains(duplicateKey)) return failure(QStringLiteral("同一事件不能重复写入同一目标字段"));
        if (previous == next) return failure(label + QStringLiteral("没有实际变化"));
        used.insert(duplicateKey);
        effects.append(normalized);
        changes.append(QVariantMap{{"label", label}, {"before", stringValue(previous)}, {"after", stringValue(next)}});
        if (type == QLatin1String("relation") && !nextNote.toString().isEmpty() && previousNote != nextNote)
            changes.append(QVariantMap{{"label", label + QStringLiteral(" · 说明")},
                                       {"before", stringValue(previousNote)}, {"after", stringValue(nextNote)}});
    }
    const QVariantMap event = {{"id", QUuid::createUuid().toString(QUuid::WithoutBraces)},
                               {"chapterId", chapterId}, {"sceneId", sceneId}, {"beatId", beatId},
                               {"order", order}, {"title", title}, {"note", draft.value("note").toString().trimmed()},
                               {"status", QStringLiteral("confirmed")}, {"effects", effects}};
    return {{"valid", true}, {"event", event}, {"changes", changes}};
}
