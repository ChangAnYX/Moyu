#include "appcontroller.h"
#include "ui/diagnostics/perftrace.h"

#include <QJsonDocument>
#include <QUuid>
#include <algorithm>

namespace {
QString uid() { return QUuid::createUuid().toString(QUuid::WithoutBraces); }

QString targetId(const QVariantMap &effect)
{
    for (const QString &key : {QStringLiteral("target_id"), QStringLiteral("charId"),
                               QStringLiteral("loreId"), QStringLiteral("relationId"),
                               QStringLiteral("itemId"), QStringLiteral("capabilityId"),
                               QStringLiteral("subjectId")}) {
        const QString id = effect.value(key).toString();
        if (!id.isEmpty()) return id;
    }
    return {};
}

QVector<QVariantMap> eventEffectRows(const QVariantList &effects)
{
    QVector<QVariantMap> rows;
    for (const QVariant &value : effects) {
        const QVariantMap effect = value.toMap();
        rows.append({{"effect_type", effect.value("type")}, {"target_id", targetId(effect)},
                     {"payload_json", QString::fromUtf8(
                         QJsonDocument::fromVariant(effect).toJson(QJsonDocument::Compact))}});
    }
    return rows;
}

int rowById(const QVariantList &rows, const QString &id)
{
    for (int i = 0; i < rows.size(); ++i)
        if (rows.at(i).toMap().value("id").toString() == id) return i;
    return -1;
}

QVariantMap endpoint(const StoryTimeline::Data &data, const QString &type, const QString &id)
{
    const QVector<QVariantMap> &rows = type == QLatin1String("lore") ? data.lore : data.characters;
    for (const QVariantMap &row : rows)
        if (row.value("id").toString() == id) return row;
    return {};
}
}

StoryTimeline::Data AppController::storyData() const
{
    return {m_chapters.items(), m_characters.items(), m_lore.items(), m_relations, m_items};
}

QString AppController::writingPosition() const
{
    const QString key = currentProjectId() + ':' + m_selectedChapterId;
    const QString saved = m_writingPositionByChapter.value(key);
    for (const QVariant &value : writingPositionOptions())
        if (value.toMap().value("id").toString() == saved) return saved;
    return {};
}

QVariantList AppController::writingPositionOptions() const
{
    const QVariantMap chapter = chapterById(m_selectedChapterId);
    if (chapter.isEmpty()) return {};
    QVariantList options{QVariantMap{{"id", QString()}, {"title", QStringLiteral("本章开场")}}};
    int sceneNumber = 0;
    for (const QVariant &sceneValue : chapter.value("scenes").toList()) {
        const QVariantMap scene = sceneValue.toMap();
        ++sceneNumber;
        const QString sceneId = scene.value("id").toString();
        options.append(QVariantMap{{"id", sceneId},
                                   {"title", QStringLiteral("场景 %1 · %2之前")
                                                 .arg(sceneNumber).arg(scene.value("title").toString())}});
        for (const QVariant &beatValue : scene.value("beats").toList()) {
            const QVariantMap beat = beatValue.toMap();
            options.append(QVariantMap{{"id", "beat:" + beat.value("id").toString()},
                                       {"title", QStringLiteral("场景 %1 · %2后")
                                                     .arg(sceneNumber).arg(beat.value("text").toString())}});
        }
    }
    options.append(QVariantMap{{"id", QStringLiteral("__end__")},
                               {"title", QStringLiteral("本章章末")}});
    return options;
}

void AppController::setWritingPosition(const QString &positionId)
{
    if (chapterById(m_selectedChapterId).isEmpty()) return;
    bool valid = false;
    for (const QVariant &value : writingPositionOptions())
        valid |= value.toMap().value("id").toString() == positionId;
    if (!valid || writingPosition() == positionId) return;
    m_writingPositionByChapter.insert(currentProjectId() + ':' + m_selectedChapterId, positionId);
    emit aiContextChanged();
}

QVariantMap AppController::writingPoint(const QString &chapterId) const
{
    const QVariantMap chapter = chapterById(chapterId);
    if (chapter.isEmpty()) return {{"chapterId", "__start__"}};
    const QString positionId = chapterId == m_selectedChapterId ? writingPosition() : QString();
    if (positionId == QLatin1String("__end__")) return {{"chapterId", chapterId}};
    for (const QVariant &sceneValue : chapter.value("scenes").toList()) {
        const QVariantMap scene = sceneValue.toMap();
        const QString sceneId = scene.value("id").toString();
        if (positionId == sceneId)
            return {{"chapterId", chapterId}, {"sceneId", sceneId}, {"side", "before"}};
        for (const QVariant &beatValue : scene.value("beats").toList())
            if (positionId == "beat:" + beatValue.toMap().value("id").toString())
                return {{"chapterId", chapterId}, {"sceneId", sceneId},
                        {"beatId", beatValue.toMap().value("id")}, {"side", "after"}};
    }
    const int chapterIndex = m_chapters.indexOf(chapterId);
    return chapterIndex > 0
        ? QVariantMap{{"chapterId", m_chapters.itemAt(chapterIndex - 1).value("id")}}
        : QVariantMap{{"chapterId", "__start__"}};
}

void AppController::touchStory()
{
    ++m_storyRevision;
    emit storyRevisionChanged();
    emit aiContextChanged();
}

QVariantList AppController::storyNodes() const
{
    PerfTrace trace("storyNodes");
    const StoryTimeline::Data data = storyData();
    const QVariantMap latest = {{"chapterId", "__latest__"}};
    QVariantList nodes;
    for (const QVariantMap &person : data.characters) {
        const QString id = person.value("id").toString();
        const QVariantMap state = StoryTimeline::character(data, id, latest);
        nodes.append(QVariantMap{{"key", "character:" + id}, {"id", id}, {"type", "character"},
                                 {"title", state.value("displayName")}, {"kind", person.value("role")},
                                 {"color", person.value("color", QStringLiteral("#588fca"))}});
    }
    for (const QVariantMap &entry : data.lore) {
        const QString id = entry.value("id").toString();
        nodes.append(QVariantMap{{"key", "lore:" + id}, {"id", id}, {"type", "lore"},
                                 {"title", entry.value("title")}, {"kind", entry.value("subtitle")},
                                 {"color", QStringLiteral("#a78265")}});
    }
    return nodes;
}

QVariantList AppController::relationTypes() const
{
    PerfTrace trace("relationTypes");
    const StoryTimeline::Data data = storyData();
    QVariantList result;
    for (QVariantMap relation : m_relations) {
        const QString fromType = relation.value("fromType", QStringLiteral("character")).toString();
        const QString toType = relation.value("toType", QStringLiteral("character")).toString();
        relation.insert("fromType", fromType);
        relation.insert("toType", toType);
        relation.insert("fromName", endpoint(data, fromType, relation.value("from").toString()).value("title"));
        relation.insert("toName", endpoint(data, toType, relation.value("to").toString()).value("title"));
        result.append(relation);
    }
    return result;
}

QVariantList AppController::importantItems() const
{
    QVariantList result;
    for (const QVariantMap &item : m_items) result.append(item);
    return result;
}

QVariantList AppController::scenesForChapter(const QString &chapterId) const
{
    return chapterById(chapterId).value("scenes").toList();
}

QVariantList AppController::sceneCastChoices(const QString &chapterId, const QString &sceneId) const
{
    const QVariantMap chapter = chapterById(chapterId);
    if (chapter.isEmpty()) return {};
    const QVariantList chapterCast = chapter.value("castIds").toList();
    const StoryTimeline::Data data = storyData();
    const QVariantMap point{{"chapterId", chapterId}, {"sceneId", sceneId}, {"side", "before"}};
    QVariantList choices;
    for (const QVariantMap &person : m_characters.items()) {
        const QString id = person.value("id").toString();
        const QVariantMap state = StoryTimeline::character(data, id, point);
        choices.append(QVariantMap{{"id", id}, {"title", state.value("displayName", person.value("title"))},
                                   {"type", "character"}});
    }
    for (const QVariantMap &npc : m_npcs.items()) {
        const QString id = npc.value("id").toString();
        if (chapterCast.contains(id))
            choices.append(QVariantMap{{"id", id}, {"title", npc.value("title")}, {"type", "npc"}});
    }
    return choices;
}

QVariantList AppController::storyEvents(const QString &type, const QString &id) const
{
    PerfTrace trace("storyEvents", type + ':' + id);
    const StoryTimeline::Data data = storyData();
    QVariantList result;
    for (const QVariant &value : StoryTimeline::orderedEvents(data, {{"chapterId", "__latest__"}})) {
        QVariantMap event = value.toMap();
        if (!type.isEmpty() && !StoryTimeline::affects(data, event, type, id)) continue;
        const QVariantMap chapter = chapterById(event.value("chapterId").toString());
        event.insert("chapterTitle", chapter.value("title"));
        event.insert("chapterNumber", chapter.value("number"));
        result.append(event);
    }
    return result;
}

QVariantList AppController::eventChanges(const QString &chapterId, const QString &eventId) const
{
    StoryTimeline::Data data = storyData();
    for (QVariantMap &chapter : data.chapters) {
        if (chapter.value("id").toString() != chapterId) continue;
        const QVariantList events = chapter.value("events").toList();
        QVariantMap target;
        for (const QVariant &value : events) {
            const QVariantMap event = value.toMap();
            if (event.value("id").toString() == eventId) {
                target = event;
                break;
            }
        }
        if (target.isEmpty()) return {};
        QVariantList earlier;
        for (const QVariant &value : events) {
            const QVariantMap event = value.toMap();
            if (event.value("id").toString() == eventId) continue;
            const bool sameAnchor = event.value("sceneId") == target.value("sceneId")
                && event.value("beatId") == target.value("beatId");
            if (sameAnchor && event.value("order").toInt() >= target.value("order").toInt()) continue;
            earlier.append(event);
        }
        chapter.insert("events", earlier);
        const QVariantMap review = StoryTimeline::preview(data, chapterId, target);
        return review.value("valid").toBool() ? review.value("changes").toList() : QVariantList{};
    }
    return {};
}

QVariantList AppController::changeProposals(const QString &chapterId) const
{
    return chapterById(chapterId).value("changeProposals").toList();
}

QVariantMap AppController::characterState(const QString &id, const QVariantMap &point) const
{
    PerfTrace trace("characterState", id);
    return StoryTimeline::character(storyData(), id, point);
}

QVariantMap AppController::characterProgression(const QString &id) const
{
    PerfTrace trace("characterProgression", id);
    if (m_characterProgressionCacheRevision != m_storyRevision) {
        m_characterProgressionCache.clear();
        m_characterProgressionCacheRevision = m_storyRevision;
    }
    const auto cached = m_characterProgressionCache.constFind(id);
    if (cached != m_characterProgressionCache.cend()) {
        trace.lap("cacheHit");
        return cached.value();
    }
    const QVariantMap result = StoryTimeline::characterProgression(storyData(), id);
    trace.lap("build");
    if (m_characterProgressionCache.size() >= 8) m_characterProgressionCache.clear();
    m_characterProgressionCache.insert(id, result);
    return result;
}

QVariantMap AppController::loreState(const QString &id, const QVariantMap &point) const
{
    PerfTrace trace("loreState", id);
    return StoryTimeline::lore(storyData(), id, point);
}

QVariantMap AppController::relationState(const QString &id, const QVariantMap &point) const
{
    PerfTrace trace("relationState", id);
    return StoryTimeline::relation(storyData(), id, point);
}

QVariantMap AppController::itemState(const QString &id, const QVariantMap &point) const
{
    return StoryTimeline::item(storyData(), id, point);
}

QVariantMap AppController::previewChange(const QString &chapterId, const QVariantMap &draft) const
{
    return StoryTimeline::preview(storyData(), chapterId, draft);
}

QString AppController::saveChangeProposal(const QString &chapterId, const QVariantMap &draft)
{
    const QVariantMap chapter = chapterById(chapterId);
    if (chapter.isEmpty() || draft.value("title").toString().trimmed().isEmpty()
        || draft.value("effects").toList().isEmpty()) {
        emit toastRequested(QStringLiteral("候选需要标题和至少一项影响"));
        return {};
    }
    QVariantList proposals = chapter.value("changeProposals").toList();
    const QString existingId = draft.value("proposalId").toString();
    const int row = rowById(proposals, existingId);
    QVariantMap proposal = draft;
    QVariantMap fields{{"title", draft.value("title")}, {"note", draft.value("note", QString())},
        {"effects_json", QString::fromUtf8(QJsonDocument::fromVariant(draft.value("effects"))
                                     .toJson(QJsonDocument::Compact))}};
    if (draft.contains("sceneId")) fields.insert("scene_id", draft.value("sceneId"));
    if (draft.contains("beatId")) fields.insert("beat_id", draft.value("beatId"));
    QString id = row >= 0 ? existingId : uid();
    if (m_databaseMode) {
        if (row >= 0) {
            if (!m_store.timeline().updateProposal(id, fields)) {
                emit toastRequested(QStringLiteral("保存候选失败：") + m_store.error()); return {};
            }
        } else {
            id = m_store.timeline().createProposal(chapterId, fields);
            if (id.isEmpty()) {
                emit toastRequested(QStringLiteral("保存候选失败：") + m_store.error()); return {};
            }
        }
    }
    proposal.insert("id", id);
    proposal.remove("proposalId");
    proposal.insert("status", QStringLiteral("pending"));
    if (row >= 0) proposals[row] = proposal;
    else proposals.append(proposal);
    m_chapters.setItemValue(chapterId, "changeProposals", proposals);
    touchStory();
    emit toastRequested(QStringLiteral("已保存待确认候选，状态未改变"));
    return id;
}

bool AppController::confirmChange(const QString &chapterId, const QVariantMap &draft)
{
    const QVariantMap result = previewChange(chapterId, draft);
    if (!result.value("valid").toBool()) {
        emit toastRequested(result.value("error").toString());
        return false;
    }
    QVariantMap event = result.value("event").toMap();
    const QString proposalId = draft.value("proposalId").toString();
    if (m_databaseMode) {
        const QVariantMap fields{{"title", event.value("title")}, {"note", event.value("note", QString())},
            {"scene_id", event.value("sceneId")}, {"beat_id", event.value("beatId")},
            {"event_order", event.value("order", 0)}};
        const QString id = proposalId.isEmpty()
            ? m_store.timeline().createEventWithEffects(chapterId, fields,
                                                        eventEffectRows(event.value("effects").toList()))
            : m_store.timeline().confirmProposal(proposalId, fields,
                                                 eventEffectRows(event.value("effects").toList()));
        if (id.isEmpty()) {
            emit toastRequested(QStringLiteral("确认事件失败：") + m_store.error()); return false;
        }
        event.insert("id", id);
    }
    QVariantList events = chapterById(chapterId).value("events").toList();
    events.append(event);
    m_chapters.setItemValue(chapterId, "events", events);
    if (!proposalId.isEmpty()) {
        if (m_databaseMode) {
            QVariantList proposals = changeProposals(chapterId);
            const int row = rowById(proposals, proposalId);
            if (row >= 0) proposals.removeAt(row);
            m_chapters.setItemValue(chapterId, "changeProposals", proposals);
        } else discardProposal(chapterId, proposalId);
    }
    touchStory();
    emit toastRequested(QStringLiteral("剧情事件已确认"));
    return true;
}

bool AppController::confirmProposal(const QString &chapterId, const QString &proposalId)
{
    const QVariantList proposals = changeProposals(chapterId);
    const int row = rowById(proposals, proposalId);
    if (row < 0) return false;
    QVariantMap draft = proposals.at(row).toMap();
    draft.insert("proposalId", proposalId);
    return confirmChange(chapterId, draft);
}

void AppController::discardProposal(const QString &chapterId, const QString &proposalId)
{
    QVariantList proposals = changeProposals(chapterId);
    const int row = rowById(proposals, proposalId);
    if (row < 0) return;
    if (m_databaseMode && !m_store.timeline().deleteProposal(proposalId)) {
        emit toastRequested(QStringLiteral("删除候选失败：") + m_store.error()); return;
    }
    proposals.removeAt(row);
    m_chapters.setItemValue(chapterId, "changeProposals", proposals);
    touchStory();
}

bool AppController::revokeEvent(const QString &chapterId, const QString &eventId)
{
    QVariantList events = chapterById(chapterId).value("events").toList();
    const int row = rowById(events, eventId);
    if (row < 0) return false;
    if (m_databaseMode && !m_store.timeline().deleteEvent(eventId)) {
        emit toastRequested(QStringLiteral("撤销事件失败：") + m_store.error()); return false;
    }
    events.removeAt(row);
    m_chapters.setItemValue(chapterId, "events", events);
    touchStory();
    emit toastRequested(QStringLiteral("已撤销确认，相关状态已重算"));
    return true;
}

bool AppController::moveEvent(const QString &chapterId, const QString &eventId, int direction)
{
    QVariantList events = chapterById(chapterId).value("events").toList();
    const int row = rowById(events, eventId);
    if (row < 0 || (direction != -1 && direction != 1)) return false;
    const QVariantMap current = events.at(row).toMap();
    int neighbor = -1;
    for (int i = 0; i < events.size(); ++i) {
        if (i == row) continue;
        const QVariantMap other = events.at(i).toMap();
        if (other.value("sceneId") != current.value("sceneId") || other.value("beatId") != current.value("beatId")) continue;
        if (direction < 0 && other.value("order").toInt() < current.value("order").toInt()
            && (neighbor < 0 || other.value("order").toInt() > events.at(neighbor).toMap().value("order").toInt())) neighbor = i;
        if (direction > 0 && other.value("order").toInt() > current.value("order").toInt()
            && (neighbor < 0 || other.value("order").toInt() < events.at(neighbor).toMap().value("order").toInt())) neighbor = i;
    }
    if (neighbor < 0) return false;
    QVariantMap other = events.at(neighbor).toMap();
    QVariantMap changed = current;
    changed.insert("order", other.value("order"));
    other.insert("order", current.value("order"));
    events[row] = changed;
    events[neighbor] = other;
    if (m_databaseMode) {
        QStringList ids;
        for (const QVariant &value : events) ids.append(value.toMap().value("id").toString());
        if (!m_store.timeline().reorderEvents(chapterId, ids)) {
            emit toastRequested(QStringLiteral("移动事件失败：") + m_store.error()); return false;
        }
    }
    m_chapters.setItemValue(chapterId, "events", events);
    touchStory();
    return true;
}

QString AppController::addScene(const QString &chapterId)
{
    if (chapterById(chapterId).isEmpty()) return {};
    QVariantList scenes = scenesForChapter(chapterId);
    const QString title = QStringLiteral("场景 %1").arg(scenes.size() + 1);
    const QString id = m_databaseMode
        ? m_store.writing().createScene(chapterId, {{"title", title}, {"sort_order", scenes.size()}})
        : uid();
    if (id.isEmpty()) { emit toastRequested(QStringLiteral("创建场景失败：") + m_store.error()); return {}; }
    scenes.append(QVariantMap{{"id", id}, {"title", title},
                              {"summary", QString()}, {"castIds", QVariantList{}},
                              {"beats", QVariantList{}}, {"interactions", QVariantList{}},
                              {"emotion", QString()}, {"dialogue", QString()}, {"focus", QString()}});
    m_chapters.setItemValue(chapterId, "scenes", scenes);
    touchStory();
    return id;
}

void AppController::updateSceneField(const QString &chapterId, const QString &sceneId,
                                      const QString &field, const QString &value)
{
    if (!QSet<QString>{"title", "summary", "emotion", "dialogue", "focus"}.contains(field)) return;
    QVariantList scenes = scenesForChapter(chapterId);
    const int row = rowById(scenes, sceneId);
    if (row < 0) return;
    QVariantMap scene = scenes.at(row).toMap();
    if (scene.value(field).toString() == value) return;
    if (m_databaseMode && !m_store.writing().updateScene(sceneId, {{field, value}})) {
        emit toastRequested(QStringLiteral("保存场景失败：") + m_store.error()); return;
    }
    scene.insert(field, value);
    scenes[row] = scene;
    m_chapters.setItemValue(chapterId, "scenes", scenes);
    touchStory();
}

void AppController::toggleSceneCast(const QString &chapterId, const QString &sceneId,
                                     const QString &characterId, bool selected)
{
    const bool profile = m_characters.indexOf(characterId) >= 0;
    const QVariantMap chapter = chapterById(chapterId);
    QVariantList chapterCast = chapter.value("castIds").toList();
    if (chapter.isEmpty() || (!profile && (m_npcs.indexOf(characterId) < 0
                                               || !chapterCast.contains(characterId)))) return;
    QVariantList scenes = scenesForChapter(chapterId);
    const int row = rowById(scenes, sceneId);
    if (row < 0) return;
    QVariantMap scene = scenes.at(row).toMap();
    QVariantList cast = scene.value("castIds").toList();
    if (cast.contains(characterId) == selected) return;
    if (selected && !cast.contains(characterId)) cast.append(characterId);
    if (!selected) cast.removeAll(characterId);
    if (m_databaseMode) {
        QStringList ids;
        for (const QVariant &value : cast) ids.append(value.toString());
        if (!m_store.writing().setSceneCast(sceneId, ids)) {
            emit toastRequested(QStringLiteral("保存场景登场失败：") + m_store.error()); return;
        }
    }
    scene.insert("castIds", cast);
    scenes[row] = scene;
    m_chapters.setItemValue(chapterId, "scenes", scenes);
    if (selected && profile && !chapterCast.contains(characterId)) {
        chapterCast.append(characterId);
        if (m_databaseMode) {
            QStringList ids;
            for (const QVariant &value : chapterCast) ids.append(value.toString());
            if (!m_store.writing().setChapterCast(chapterId, ids)) {
                emit toastRequested(QStringLiteral("保存章节登场失败：") + m_store.error()); return;
            }
        }
        m_chapters.setItemValue(chapterId, "castIds", chapterCast);
        syncCastSummaries();
    }
    touchStory();
}

bool AppController::removeScene(const QString &chapterId, const QString &sceneId)
{
    const QVariantMap chapter = chapterById(chapterId);
    for (const QVariant &value : chapter.value("events").toList())
        if (value.toMap().value("sceneId").toString() == sceneId) {
            emit toastRequested(QStringLiteral("场景已有确认事件，请先处理事件历史"));
            return false;
        }
    for (const QVariant &value : chapter.value("changeProposals").toList())
        if (value.toMap().value("sceneId").toString() == sceneId) {
            emit toastRequested(QStringLiteral("场景已有待确认候选，请先处理候选"));
            return false;
        }
    QVariantList scenes = scenesForChapter(chapterId);
    const int row = rowById(scenes, sceneId);
    if (row < 0) return false;
    if (m_databaseMode && !m_store.writing().deleteScene(sceneId)) {
        emit toastRequested(QStringLiteral("删除场景失败：") + m_store.error()); return false;
    }
    scenes.removeAt(row);
    m_chapters.setItemValue(chapterId, "scenes", scenes);
    touchStory();
    return true;
}

QString AppController::addBeat(const QString &chapterId, const QString &sceneId)
{
    QVariantList scenes = scenesForChapter(chapterId);
    const int row = rowById(scenes, sceneId);
    if (row < 0) return {};
    QVariantMap scene = scenes.at(row).toMap();
    QVariantList beats = scene.value("beats").toList();
    const QString id = m_databaseMode
        ? m_store.writing().createBeat(sceneId, {{"text", QStringLiteral("新节拍")},
                                                {"sort_order", beats.size()}})
        : uid();
    if (id.isEmpty()) { emit toastRequested(QStringLiteral("创建节拍失败：") + m_store.error()); return {}; }
    beats.append(QVariantMap{{"id", id}, {"text", QStringLiteral("新节拍")}});
    scene.insert("beats", beats);
    scenes[row] = scene;
    m_chapters.setItemValue(chapterId, "scenes", scenes);
    touchStory();
    return id;
}

void AppController::updateBeat(const QString &chapterId, const QString &sceneId,
                               const QString &beatId, const QString &text)
{
    QVariantList scenes = scenesForChapter(chapterId);
    const int row = rowById(scenes, sceneId);
    if (row < 0) return;
    QVariantMap scene = scenes.at(row).toMap();
    QVariantList beats = scene.value("beats").toList();
    const int beatRow = rowById(beats, beatId);
    if (beatRow < 0) return;
    if (m_databaseMode && !m_store.writing().updateBeat(beatId, {{"text", text}})) {
        emit toastRequested(QStringLiteral("保存节拍失败：") + m_store.error()); return;
    }
    QVariantMap beat = beats.at(beatRow).toMap();
    beat.insert("text", text);
    beats[beatRow] = beat;
    scene.insert("beats", beats);
    scenes[row] = scene;
    m_chapters.setItemValue(chapterId, "scenes", scenes);
    touchStory();
}

void AppController::requestMoveBeat(const QString &chapterId, const QString &sceneId,
                                    const QString &beatId, int direction)
{
    if (direction != -1 && direction != 1) return;
    const QVariantList scenes = scenesForChapter(chapterId);
    const int sceneRow = rowById(scenes, sceneId);
    if (sceneRow < 0) return;
    const QVariantList beats = scenes.at(sceneRow).toMap().value("beats").toList();
    const int beatRow = rowById(beats, beatId);
    if (beatRow < 0 || beatRow + direction < 0 || beatRow + direction >= beats.size()) return;
    const QVariantList events = chapterById(chapterId).value("events").toList();
    for (const QVariant &value : events) {
        const QVariantMap event = value.toMap();
        if (event.value("sceneId").toString() == sceneId && !event.value("beatId").toString().isEmpty()) {
            emit confirmRequested("move-beat", chapterId + "|" + sceneId + "|" + beatId
                                  + "|" + QString::number(direction));
            return;
        }
    }
    moveBeat(chapterId, sceneId, beatId, direction);
}

bool AppController::moveBeat(const QString &chapterId, const QString &sceneId,
                             const QString &beatId, int direction)
{
    if (direction != -1 && direction != 1) return false;
    QVariantList scenes = scenesForChapter(chapterId);
    const int sceneRow = rowById(scenes, sceneId);
    if (sceneRow < 0) return false;
    QVariantMap scene = scenes.at(sceneRow).toMap();
    QVariantList beats = scene.value("beats").toList();
    const int beatRow = rowById(beats, beatId);
    const int target = beatRow + direction;
    if (beatRow < 0 || target < 0 || target >= beats.size()) return false;
    const QVariant moved = beats.at(beatRow);
    beats[beatRow] = beats.at(target);
    beats[target] = moved;
    if (m_databaseMode) {
        QStringList ids;
        for (const QVariant &value : beats) ids.append(value.toMap().value("id").toString());
        if (!m_store.writing().reorderBeats(sceneId, ids)) {
            emit toastRequested(QStringLiteral("移动节拍失败：") + m_store.error()); return false;
        }
    }
    scene.insert("beats", beats);
    scenes[sceneRow] = scene;
    m_chapters.setItemValue(chapterId, "scenes", scenes);
    touchStory();
    emit toastRequested(QStringLiteral("节拍已移动；事件位置与后续状态已重算"));
    return true;
}

bool AppController::removeBeat(const QString &chapterId, const QString &sceneId, const QString &beatId)
{
    const QVariantMap chapter = chapterById(chapterId);
    for (const QString &field : {"events", "changeProposals"})
        for (const QVariant &value : chapter.value(field).toList())
            if (value.toMap().value("beatId").toString() == beatId) {
                emit toastRequested(QStringLiteral("节拍已有事件或候选引用"));
                return false;
            }
    QVariantList scenes = scenesForChapter(chapterId);
    const int row = rowById(scenes, sceneId);
    if (row < 0) return false;
    QVariantMap scene = scenes.at(row).toMap();
    QVariantList beats = scene.value("beats").toList();
    const int beatRow = rowById(beats, beatId);
    if (beatRow < 0) return false;
    if (m_databaseMode && !m_store.writing().deleteBeat(beatId)) {
        emit toastRequested(QStringLiteral("删除节拍失败：") + m_store.error()); return false;
    }
    beats.removeAt(beatRow);
    scene.insert("beats", beats);
    scenes[row] = scene;
    m_chapters.setItemValue(chapterId, "scenes", scenes);
    touchStory();
    return true;
}

QString AppController::addInteraction(const QString &chapterId, const QString &sceneId)
{
    QVariantList scenes = scenesForChapter(chapterId);
    const int row = rowById(scenes, sceneId);
    if (row < 0) return {};
    QVariantMap scene = scenes.at(row).toMap();
    QVariantList interactions = scene.value("interactions").toList();
    const QString id = m_databaseMode
        ? m_store.writing().createInteraction(sceneId, {{"sort_order", interactions.size()}})
        : uid();
    if (id.isEmpty()) { emit toastRequested(QStringLiteral("创建互动失败：") + m_store.error()); return {}; }
    interactions.append(QVariantMap{{"id", id}, {"summary", QString()}, {"relationIds", QVariantList{}}});
    scene.insert("interactions", interactions);
    scenes[row] = scene;
    m_chapters.setItemValue(chapterId, "scenes", scenes);
    touchStory();
    return id;
}

void AppController::updateInteraction(const QString &chapterId, const QString &sceneId,
                                      const QString &interactionId, const QString &text)
{
    QVariantList scenes = scenesForChapter(chapterId);
    const int row = rowById(scenes, sceneId);
    if (row < 0) return;
    QVariantMap scene = scenes.at(row).toMap();
    QVariantList interactions = scene.value("interactions").toList();
    const int interactionRow = rowById(interactions, interactionId);
    if (interactionRow < 0) return;
    if (m_databaseMode && !m_store.writing().updateInteraction(interactionId,
                                                                {{"summary", text}})) {
        emit toastRequested(QStringLiteral("保存互动失败：") + m_store.error()); return;
    }
    QVariantMap interaction = interactions.at(interactionRow).toMap();
    interaction.insert("summary", text);
    interactions[interactionRow] = interaction;
    scene.insert("interactions", interactions);
    scenes[row] = scene;
    m_chapters.setItemValue(chapterId, "scenes", scenes);
    touchStory();
}

void AppController::toggleInteractionRelation(const QString &chapterId, const QString &sceneId,
                                               const QString &interactionId, const QString &relationId, bool selected)
{
    if (std::none_of(m_relations.cbegin(), m_relations.cend(), [&relationId](const QVariantMap &relation) {
        return relation.value("id").toString() == relationId;
    })) return;
    QVariantList scenes = scenesForChapter(chapterId);
    const int row = rowById(scenes, sceneId);
    if (row < 0) return;
    QVariantMap scene = scenes.at(row).toMap();
    QVariantList interactions = scene.value("interactions").toList();
    const int interactionRow = rowById(interactions, interactionId);
    if (interactionRow < 0) return;
    QVariantMap interaction = interactions.at(interactionRow).toMap();
    QVariantList ids = interaction.value("relationIds").toList();
    if (selected && !ids.contains(relationId)) ids.append(relationId);
    if (!selected) ids.removeAll(relationId);
    if (m_databaseMode) {
        QStringList relationIds;
        for (const QVariant &value : ids) relationIds.append(value.toString());
        if (!m_store.writing().setInteractionRelations(interactionId, relationIds)) {
            emit toastRequested(QStringLiteral("保存互动关系失败：") + m_store.error()); return;
        }
    }
    interaction.insert("relationIds", ids);
    interactions[interactionRow] = interaction;
    scene.insert("interactions", interactions);
    scenes[row] = scene;
    m_chapters.setItemValue(chapterId, "scenes", scenes);
    touchStory();
}

void AppController::removeInteraction(const QString &chapterId, const QString &sceneId, const QString &interactionId)
{
    QVariantList scenes = scenesForChapter(chapterId);
    const int row = rowById(scenes, sceneId);
    if (row < 0) return;
    QVariantMap scene = scenes.at(row).toMap();
    QVariantList interactions = scene.value("interactions").toList();
    const int interactionRow = rowById(interactions, interactionId);
    if (interactionRow < 0) return;
    if (m_databaseMode && !m_store.writing().deleteInteraction(interactionId)) {
        emit toastRequested(QStringLiteral("删除互动失败：") + m_store.error()); return;
    }
    interactions.removeAt(interactionRow);
    scene.insert("interactions", interactions);
    scenes[row] = scene;
    m_chapters.setItemValue(chapterId, "scenes", scenes);
    touchStory();
}

QString AppController::createRelationType(const QVariantMap &values)
{
    const StoryTimeline::Data data = storyData();
    const QString fromType = values.value("fromType").toString();
    const QString toType = values.value("toType").toString();
    const QString from = values.value("from").toString();
    const QString to = values.value("to").toString();
    const QString label = values.value("label").toString().trimmed();
    if (!QSet<QString>{"character", "lore"}.contains(fromType) || !QSet<QString>{"character", "lore"}.contains(toType)
        || endpoint(data, fromType, from).isEmpty() || endpoint(data, toType, to).isEmpty()
        || (fromType == toType && from == to) || label.isEmpty()) {
        emit toastRequested(QStringLiteral("请选择两个不同对象并填写关系类型"));
        return {};
    }
    const QString id = m_databaseMode
        ? m_store.story().createRelation(m_project.value("id").toString(),
            {{"from_kind", fromType}, {"from_id", from}, {"to_kind", toType},
             {"to_id", to}, {"label", label},
             {"direction", values.value("direction", QStringLiteral("both"))},
             {"note", values.value("note").toString().trimmed()},
             {"initial_active", values.value("initialActive", false).toBool() ? 1 : 0}})
        : uid();
    if (id.isEmpty()) { emit toastRequested(QStringLiteral("创建关系失败：") + m_store.error()); return {}; }
    m_relations.append(QVariantMap{{"id", id}, {"from", from}, {"fromType", fromType},
                                   {"to", to}, {"toType", toType}, {"label", label},
                                   {"direction", values.value("direction", QStringLiteral("both"))},
                                   {"note", values.value("note").toString().trimmed()},
                                   {"initialActive", values.value("initialActive", false).toBool()}});
    rebuildSelectedRelations();
    touchStory();
    emit toastRequested(QStringLiteral("已创建关系类型；起点不存在的关系需由事件建立"));
    return id;
}

QString AppController::addImportantItem(const QString &characterId, const QString &name,
                                        const QString &note, bool initiallyHeld)
{
    if (m_characters.indexOf(characterId) < 0 || name.trimmed().isEmpty()) return {};
    const QString id = m_databaseMode
        ? m_store.story().createImportantItem(m_project.value("id").toString(),
            {{"name", name.trimmed()}, {"note", note.trimmed()},
             {"initial_owner_id", characterId}, {"initial_held", initiallyHeld ? 1 : 0}})
        : uid();
    if (id.isEmpty()) { emit toastRequested(QStringLiteral("创建道具失败：") + m_store.error()); return {}; }
    m_items.append(QVariantMap{{"id", id}, {"name", name.trimmed()}, {"note", note.trimmed()},
                               {"initialOwnerId", characterId}, {"initialHeld", initiallyHeld}});
    touchStory();
    return id;
}

QString AppController::addCapability(const QString &characterId, const QString &name,
                                     const QString &note, bool initiallyUnlocked)
{
    QVariantMap character = characterById(characterId);
    if (character.isEmpty() || name.trimmed().isEmpty()) return {};
    QVariantList capabilities = character.value("capabilityCatalog").toList();
    const QString id = m_databaseMode
        ? m_store.story().createCapability(characterId,
            {{"name", name.trimmed()}, {"note", note.trimmed()},
             {"initial_unlocked", initiallyUnlocked ? 1 : 0},
             {"sort_order", capabilities.size()}})
        : uid();
    if (id.isEmpty()) { emit toastRequested(QStringLiteral("创建能力失败：") + m_store.error()); return {}; }
    capabilities.append(QVariantMap{{"id", id}, {"name", name.trimmed()}, {"note", note.trimmed()},
                                    {"initialUnlocked", initiallyUnlocked}});
    m_characters.setItemValue(characterId, "capabilityCatalog", capabilities);
    touchStory();
    return id;
}

void AppController::openEventSource(const QString &chapterId, const QString &eventId)
{
    if (m_chapters.indexOf(chapterId) < 0) return;
    setSelectedChapterId(chapterId);
    setModule(QStringLiteral("outline"));
    emit sourceRequested(chapterId, eventId);
}
