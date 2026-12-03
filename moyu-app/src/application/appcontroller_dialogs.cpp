#include "appcontroller.h"

#include <QRegularExpression>
#include <QUuid>
#include <algorithm>

namespace {
QString newId() { return QUuid::createUuid().toString(QUuid::WithoutBraces); }

QStringList idsFrom(const QVariantMap &chapter)
{
    QStringList ids;
    for (const QVariant &value : chapter.value("castIds").toList())
        ids.append(value.toString());
    return ids;
}

int textLength(const QString &text)
{
    int count = 0;
    for (const QChar character : text)
        count += !character.isSpace();
    return count;
}

QString joinedFields(const QVariantMap &item, const QStringList &fields)
{
    QStringList lines;
    for (const QString &field : fields) {
        const QString value = item.value(field).toString().trimmed();
        if (!value.isEmpty()) lines.append(value);
    }
    return lines.join('\n');
}

QVariantMap findById(const QVector<QVariantMap> &items, const QString &id)
{
    for (const QVariantMap &item : items)
        if (item.value("id").toString() == id) return item;
    return {};
}

QString characterDocument(const QVariantMap &person,
                          const QVector<QVariantMap> &profiles,
                          const QVector<QVariantMap> &relations)
{
    const QString id = person.value("id").toString();
    QStringList relationshipNotes;
    for (const QVariantMap &relation : relations) {
        const QString from = relation.value("from").toString();
        const QString to = relation.value("to").toString();
        if (from != id && to != id) continue;
        const QVariantMap other = findById(profiles, from == id ? to : from);
        if (other.isEmpty()) continue;
        relationshipNotes.append(other.value("title").toString() + QStringLiteral("：")
                                 + relation.value("label").toString());
    }
    QStringList lines{person.value("title").toString() + QStringLiteral(" · ")
                      + person.value("role").toString()};
    const QVector<QPair<QString, QString>> fields = {
        {"identity", QStringLiteral("身份")}, {"appearance", QStringLiteral("容貌")},
        {"physique", QStringLiteral("身材")}, {"personality", QStringLiteral("性格")},
        {"background", QStringLiteral("背景")}, {"ability", QStringLiteral("能力")},
        {"habits", QStringLiteral("习惯")}, {"speech", QStringLiteral("语言")},
        {"tags", QStringLiteral("标签")}, {"body", QStringLiteral("简介")}};
    for (const auto &[key, label] : fields) {
        const QString value = person.value(key).toString().trimmed();
        lines.append(label + QStringLiteral("：") + (value.isEmpty() ? QStringLiteral("未填写") : value));
    }
    lines.append(QStringLiteral("关系：") + (relationshipNotes.isEmpty()
        ? QStringLiteral("未填写") : relationshipNotes.join(QStringLiteral("；"))));
    return lines.join('\n');
}

QString endpointName(const StoryTimeline::Data &data, const QString &type,
                     const QString &id, const QVariantMap &point)
{
    if (type == QLatin1String("lore")) return StoryTimeline::lore(data, id, point).value("title").toString();
    return StoryTimeline::character(data, id, point).value("displayName").toString();
}

QStringList activeRelations(const StoryTimeline::Data &data, const QString &type,
                            const QString &id, const QVariantMap &point)
{
    QStringList notes;
    for (const QVariantMap &relation : data.relations) {
        const QString fromType = relation.value("fromType", "character").toString();
        const QString toType = relation.value("toType", "character").toString();
        const bool from = fromType == type && relation.value("from").toString() == id;
        const bool to = toType == type && relation.value("to").toString() == id;
        if (!from && !to) continue;
        const QVariantMap state = StoryTimeline::relation(data, relation.value("id").toString(), point);
        if (!state.value("active").toBool()) continue;
        const QString other = from
            ? endpointName(data, toType, relation.value("to").toString(), point)
            : endpointName(data, fromType, relation.value("from").toString(), point);
        notes.append(other + QStringLiteral("：") + relation.value("label").toString()
                     + QStringLiteral("（") + state.value("state").toString() + QStringLiteral("）"));
    }
    return notes;
}

QString storyCharacterDocument(const StoryTimeline::Data &data, const QVariantMap &person,
                               const QVariantMap &point)
{
    const QString id = person.value("id").toString();
    const QVariantMap state = StoryTimeline::character(data, id, point);
    QStringList lines{state.value("displayName").toString() + QStringLiteral(" · ")
                      + person.value("role").toString()};
    const QVector<QPair<QString, QString>> fields = {
        {"lifeStatus", QStringLiteral("生命状态")}, {"stage", QStringLiteral("剧情阶段")},
        {"state", QStringLiteral("此刻状态")}, {"identity", QStringLiteral("实际身份")},
        {"appearance", QStringLiteral("容貌")}, {"physique", QStringLiteral("体态")},
        {"personality", QStringLiteral("性格")}, {"habits", QStringLiteral("习惯")},
        {"speech", QStringLiteral("语言")}, {"background", QStringLiteral("背景")},
        {"ability", QStringLiteral("能力描述")}, {"readerKnowledge", QStringLiteral("读者认知")}};
    for (const auto &[key, label] : fields) {
        QString value = state.value(key).toString().trimmed();
        if (key == QLatin1String("lifeStatus"))
            value = value == QLatin1String("deceased") ? QStringLiteral("已故") : QStringLiteral("存活");
        lines.append(label + QStringLiteral("：") + (value.isEmpty() ? QStringLiteral("未设置") : value));
    }
    QStringList items;
    for (const QVariant &value : state.value("items").toList()) items.append(value.toMap().value("name").toString());
    lines.append(QStringLiteral("持有重要道具：") + (items.isEmpty() ? QStringLiteral("无") : items.join(QStringLiteral("、"))));
    QStringList abilities;
    const QVariantMap abilityStates = state.value("abilityStates").toMap();
    for (const QVariant &value : state.value("capabilityCatalog").toList()) {
        const QVariantMap capability = value.toMap();
        if (abilityStates.value(capability.value("id").toString()).toBool())
            abilities.append(capability.value("name").toString());
    }
    lines.append(QStringLiteral("已解锁能力：") + (abilities.isEmpty() ? QStringLiteral("无") : abilities.join(QStringLiteral("、"))));
    const QStringList relations = activeRelations(data, "character", id, point);
    lines.append(QStringLiteral("已建立关系：") + (relations.isEmpty() ? QStringLiteral("无") : relations.join(QStringLiteral("；"))));
    return lines.join('\n');
}

QString storyLoreDocument(const StoryTimeline::Data &data, const QVariantMap &entry,
                          const QVariantMap &point)
{
    const QVariantMap state = StoryTimeline::lore(data, entry.value("id").toString(), point);
    QStringList lines{entry.value("title").toString() + QStringLiteral(" · ")
                      + entry.value("category").toString()};
    for (const auto &[key, label] : QVector<QPair<QString, QString>>{
             {"state", QStringLiteral("此刻状态")}, {"desc", QStringLiteral("核心概述")},
             {"rule", QStringLiteral("规则与条件")}, {"limits", QStringLiteral("限制 / 代价")}}) {
        const QString value = state.value(key).toString().trimmed();
        if (!value.isEmpty()) lines.append(label + QStringLiteral("：") + value);
    }
    const QStringList relations = activeRelations(data, "lore", entry.value("id").toString(), point);
    lines.append(QStringLiteral("已建立关系：") + (relations.isEmpty() ? QStringLiteral("无") : relations.join(QStringLiteral("；"))));
    return lines.join('\n');
}

QString chapterContextDocument(const StoryTimeline::Data &data, const QVariantMap &chapter,
                               const QVariantMap &point)
{
    QStringList lines{QStringLiteral("第 %1 章《%2》")
                          .arg(chapter.value("number").toInt()).arg(chapter.value("title").toString()),
                      QStringLiteral("章节内容：") + chapter.value("summary").toString()};
    const QString sceneId = point.value("sceneId").toString();
    QVariantMap focusScene;
    int sceneIndex = -1;
    const QVariantList scenes = chapter.value("scenes").toList();
    for (int i = 0; i < scenes.size(); ++i)
        if (scenes.at(i).toMap().value("id").toString() == sceneId) {
            focusScene = scenes.at(i).toMap();
            sceneIndex = i;
            break;
        }
    const QStringList cast = focusScene.isEmpty() ? idsFrom(chapter)
        : [&focusScene] {
            QStringList result;
            for (const QVariant &value : focusScene.value("castIds").toList()) result.append(value.toString());
            return result;
        }();
    QStringList names;
    for (const QString &id : cast) {
        const QVariantMap person = findById(data.characters, id);
        if (!person.isEmpty()) names.append(endpointName(data, "character", id, point));
    }
    lines.append(QStringLiteral("当前位置登场：") + (names.isEmpty() ? QStringLiteral("未指定") : names.join(QStringLiteral("、"))));
    if (!focusScene.isEmpty()) {
        lines.append(QStringLiteral("当前场景：") + focusScene.value("title").toString());
        lines.append(QStringLiteral("场景内容：") + focusScene.value("summary").toString());
        for (const QVariant &value : focusScene.value("beats").toList())
            lines.append(QStringLiteral("节拍：") + value.toMap().value("text").toString());
        for (const QString &field : {"emotion", "dialogue", "focus"}) {
            const QString value = focusScene.value(field).toString().trimmed();
            if (!value.isEmpty()) lines.append(value);
        }
    } else if (point.value("chapterId").toString() == chapter.value("id").toString()) {
        for (int i = 0; i < scenes.size(); ++i)
            lines.append(QStringLiteral("场景 %1：").arg(i + 1) + scenes.at(i).toMap().value("title").toString());
    }
    Q_UNUSED(sceneIndex)
    lines.append(QStringLiteral("当前位置已确认的人物状态："));
    for (const QString &id : cast) {
        const QVariantMap person = findById(data.characters, id);
        if (!person.isEmpty()) lines.append(storyCharacterDocument(data, person, point));
    }
    return lines.join('\n');
}
}

void AppController::initializeCastIdsFromLegacy()
{
    for (const QVariantMap &chapter : m_chapters.items()) {
        QVariantList ids;
        const QStringList names = chapter.value("cast").toString().split(
            QRegularExpression(QStringLiteral("\\s*[、,，]\\s*")), Qt::SkipEmptyParts);
        for (const QString &name : names) {
            for (const QVariantMap &person : m_characters.items()) {
                if (person.value("title").toString() == name) {
                    ids.append(person.value("id"));
                    break;
                }
            }
        }
        m_chapters.setItemValue(chapter.value("id").toString(), "castIds", ids);
    }
    syncCastSummaries();
}

void AppController::syncCastSummaries()
{
    for (const QVariantMap &chapter : m_chapters.items()) {
        QStringList names;
        for (const QString &id : idsFrom(chapter)) {
            QVariantMap person = m_characters.itemAt(m_characters.indexOf(id));
            if (person.isEmpty()) person = m_npcs.itemAt(m_npcs.indexOf(id));
            if (!person.isEmpty()) names.append(person.value("title").toString());
        }
        m_chapters.setItemValue(chapter.value("id").toString(), "cast", names.join(QStringLiteral("、")));
    }
    emit selectedChapterChanged();
    emit aiContextChanged();
}

void AppController::requestCastDialog(const QString &chapterId)
{
    if (m_chapters.indexOf(chapterId) < 0) return;
    discardCastDialog();
    m_castActive = true;
    m_castProjectId = m_project.value("id").toString();
    m_castChapterId = chapterId;
    m_castFilter = QStringLiteral("all");
    m_castSearch.clear();
    m_castProfilesDraft = m_characters.items();
    m_castNpcsDraft = m_npcs.items();
    m_castPromotions.clear();
    m_castSelected.clear();
    for (const QString &id : idsFrom(chapterById(chapterId))) m_castSelected.insert(id);
    m_castPreviewId = !m_castProfilesDraft.isEmpty()
        ? m_castProfilesDraft.first().value("id").toString()
        : !m_castNpcsDraft.isEmpty() ? m_castNpcsDraft.first().value("id").toString() : QString();
    m_newNpcDraft.clear();
    rebuildCastChoices();
    emit castDialogRequested();
}

void AppController::discardCastDialog()
{
    if (!m_castActive) return;
    m_castActive = false;
    m_castProfilesDraft.clear();
    m_castNpcsDraft.clear();
    m_castSelected.clear();
    m_castPromotions.clear();
    m_newNpcDraft.clear();
    m_castChoices.setItems({});
    emit castDialogChanged();
}

bool AppController::confirmCastDialog()
{
    if (!m_castActive || m_castProjectId != m_project.value("id").toString()
        || m_chapters.indexOf(m_castChapterId) < 0) {
        discardCastDialog();
        return false;
    }
    if (m_databaseMode) {
        QHash<QString, QString> generated;
        for (QVariantMap &person : m_castProfilesDraft) {
            const QString oldId = person.value("id").toString();
            if (!m_store.story().persona(oldId).isEmpty()) continue;
            const QString id = m_store.story().createPersona(m_castProjectId,
                {{"profile_kind", QStringLiteral("character")},
                 {"name", person.value("title")}, {"role", person.value("role")},
                 {"intro", person.value("intro", QString())},
                 {"identity_text", person.value("identity", QString())},
                 {"tags_text", person.value("tags", QString())},
                 {"appearance", person.value("appearance", QString())},
                 {"background", person.value("background", QString())},
                 {"color", person.value("color", QStringLiteral("#709bc4"))}});
            if (id.isEmpty()) { emit toastRequested(QStringLiteral("保存人物失败：") + m_store.error()); return false; }
            generated.insert(oldId, id);
            person.insert("id", id);
        }
        for (QVariantMap &npc : m_castNpcsDraft) {
            const QString oldId = npc.value("id").toString();
            QVariantMap fields{{"name", npc.value("title")}, {"role", npc.value("role")},
                {"intro", npc.value("intro", QString())},
                {"appearance", npc.value("appearance", QString())},
                {"color", npc.value("color", QStringLiteral("#709bc4"))}};
            QString id = oldId;
            if (m_store.story().persona(oldId).isEmpty()) {
                fields.insert("profile_kind", QStringLiteral("npc"));
                id = m_store.story().createPersona(m_castProjectId, fields);
            }
            else if (!m_store.story().updatePersona(oldId, fields)) id.clear();
            if (id.isEmpty()) { emit toastRequested(QStringLiteral("保存临时角色失败：") + m_store.error()); return false; }
            if (id != oldId) { generated.insert(oldId, id); npc.insert("id", id); }
        }
        QSet<QString> selected;
        for (const QString &id : std::as_const(m_castSelected)) selected.insert(generated.value(id, id));
        m_castSelected = selected;
        for (auto it = m_castPromotions.begin(); it != m_castPromotions.end(); ++it)
            it.value() = generated.value(it.value(), it.value());
    }
    m_characters.setItems(m_castProfilesDraft);
    m_npcs.setItems(m_castNpcsDraft);
    for (const QVariantMap &chapter : m_chapters.items()) {
        QStringList ids = idsFrom(chapter);
        for (QString &id : ids)
            if (m_castPromotions.contains(id)) id = m_castPromotions.value(id);
        if (chapter.value("id").toString() == m_castChapterId) {
            ids.clear();
            for (const QVariantMap &person : m_castProfilesDraft)
                if (m_castSelected.contains(person.value("id").toString()))
                    ids.append(person.value("id").toString());
            for (const QVariantMap &npc : m_castNpcsDraft)
                if (m_castSelected.contains(npc.value("id").toString()))
                    ids.append(npc.value("id").toString());
        }
        ids.removeDuplicates();
        if (m_databaseMode && !m_store.writing().setChapterCast(chapter.value("id").toString(), ids)) {
            emit toastRequested(QStringLiteral("保存登场名单失败：") + m_store.error()); return false;
        }
        QVariantList stored;
        for (const QString &id : ids) stored.append(id);
        m_chapters.setItemValue(chapter.value("id").toString(), "castIds", stored);
    }
    if (m_databaseMode) {
        for (auto it = m_castPromotions.cbegin(); it != m_castPromotions.cend(); ++it)
            if (!m_store.story().persona(it.key()).isEmpty()
                && !m_store.story().deletePersona(it.key())) {
                emit toastRequested(QStringLiteral("升级临时角色失败：") + m_store.error()); return false;
            }
    }
    for (auto session = m_referenceSessions.begin(); session != m_referenceSessions.end(); ++session) {
        for (auto promotion = m_castPromotions.cbegin(); promotion != m_castPromotions.cend(); ++promotion) {
            const QString previous = QStringLiteral("npc:") + promotion.key();
            if (session->selected.remove(previous))
                session->selected.insert(QStringLiteral("char:") + promotion.value());
        }
    }
    syncCastSummaries();
    touchStory();
    emit selectedCharacterChanged();
    emit projectChanged();
    discardCastDialog();
    emit toastRequested(QStringLiteral("登场名单已更新"));
    return true;
}

void AppController::rebuildCastChoices()
{
    QVector<QVariantMap> rows;
    if (m_castActive) {
        const auto add = [this, &rows](const QVariantMap &person, const QString &kind) {
            const QString searchable = joinedFields(person, {"title", "role", "identity", "tags",
                                                             "intro", "appearance", "background", "body"});
            if (m_castFilter != QStringLiteral("all") && m_castFilter != kind) return;
            if (!searchable.contains(m_castSearch, Qt::CaseInsensitive)) return;
            QVariantMap row = person;
            const QString id = person.value("id").toString();
            int usage = 0;
            if (kind == QStringLiteral("npc"))
                for (const QVariantMap &chapter : m_chapters.items())
                    usage += idsFrom(chapter).contains(id);
            row.insert("kind", kind);
            row.insert("selected", m_castSelected.contains(id));
            row.insert("previewing", m_castPreviewId == id);
            row.insert("usage", usage);
            row.insert("subtitle", kind == QStringLiteral("npc")
                ? QStringLiteral("%1 · %2 章使用").arg(person.value("role").toString()).arg(usage)
                : QStringLiteral("%1 · 完整人物卡").arg(person.value("role").toString()));
            rows.append(row);
        };
        for (const QVariantMap &person : m_castProfilesDraft) add(person, QStringLiteral("profile"));
        for (const QVariantMap &npc : m_castNpcsDraft) add(npc, QStringLiteral("npc"));
    }
    m_castChoices.setItems(rows);
    emit castDialogChanged();
}

QVariantMap AppController::castDialog() const
{
    QVariantMap result{{"active", m_castActive}, {"filter", m_castFilter},
                       {"search", m_castSearch}, {"selectedCount", m_castSelected.size()},
                       {"visibleCount", m_castChoices.rowCount()}, {"previewId", m_castPreviewId}};
    if (!m_castActive) return result;
    const QVariantMap chapter = chapterById(m_castChapterId);
    result.insert("chapterLabel", QStringLiteral("第 %1 章 · %2")
                  .arg(chapter.value("number").toInt()).arg(chapter.value("title").toString()));
    if (m_castPreviewId == QStringLiteral("__new__")) {
        result.insert("previewKind", "new");
        result.insert("preview", m_newNpcDraft);
        return result;
    }
    QVariantMap person = findById(m_castProfilesDraft, m_castPreviewId);
    if (!person.isEmpty()) {
        result.insert("previewKind", "profile");
        result.insert("preview", person);
        result.insert("profileText", characterDocument(person, m_castProfilesDraft, m_relations));
        return result;
    }
    person = findById(m_castNpcsDraft, m_castPreviewId);
    if (!person.isEmpty()) {
        int usage = 0;
        for (const QVariantMap &item : m_chapters.items()) usage += idsFrom(item).contains(m_castPreviewId);
        result.insert("previewKind", "npc");
        result.insert("preview", person);
        result.insert("usage", usage);
        result.insert("previewSelected", m_castSelected.contains(m_castPreviewId));
    } else {
        result.insert("previewKind", "empty");
    }
    return result;
}

void AppController::setCastFilter(const QString &filter)
{
    if (!m_castActive || !QStringList{"all", "profile", "npc"}.contains(filter)) return;
    m_castFilter = filter;
    rebuildCastChoices();
}

void AppController::setCastSearch(const QString &query)
{
    if (!m_castActive || m_castSearch == query) return;
    m_castSearch = query;
    rebuildCastChoices();
}

void AppController::toggleCastChoice(const QString &id, bool selected)
{
    if (!m_castActive || (findById(m_castProfilesDraft, id).isEmpty()
                          && findById(m_castNpcsDraft, id).isEmpty())) return;
    if (selected) m_castSelected.insert(id); else m_castSelected.remove(id);
    rebuildCastChoices();
}

void AppController::previewCastChoice(const QString &id)
{
    if (!m_castActive || (findById(m_castProfilesDraft, id).isEmpty()
                          && findById(m_castNpcsDraft, id).isEmpty())) return;
    m_castPreviewId = id;
    rebuildCastChoices();
}

void AppController::beginNewNpc()
{
    if (!m_castActive) return;
    m_newNpcDraft = {{"title", ""}, {"role", ""}, {"intro", ""}, {"appearance", ""}};
    m_castPreviewId = QStringLiteral("__new__");
    rebuildCastChoices();
}

void AppController::setCastNpcField(const QString &field, const QString &value)
{
    if (!m_castActive || !QStringList{"title", "role", "intro", "appearance"}.contains(field)) return;
    if (m_castPreviewId == QStringLiteral("__new__")) {
        m_newNpcDraft.insert(field, value);
        emit castDialogChanged();
        return;
    }
    for (QVariantMap &npc : m_castNpcsDraft) {
        if (npc.value("id").toString() != m_castPreviewId) continue;
        npc.insert(field, value);
        rebuildCastChoices();
        return;
    }
}

bool AppController::addCastNpc()
{
    if (!m_castActive || m_castPreviewId != QStringLiteral("__new__")) return false;
    const QString name = m_newNpcDraft.value("title").toString().trimmed();
    if (name.isEmpty()) {
        emit toastRequested(QStringLiteral("请填写临时角色姓名"));
        return false;
    }
    m_newNpcDraft.insert("id", newId());
    m_newNpcDraft.insert("title", name);
    if (m_newNpcDraft.value("role").toString().trimmed().isEmpty())
        m_newNpcDraft.insert("role", QStringLiteral("临时角色"));
    m_newNpcDraft.insert("color", QStringLiteral("#709bc4"));
    m_castNpcsDraft.append(m_newNpcDraft);
    m_castPreviewId = m_newNpcDraft.value("id").toString();
    m_castSelected.insert(m_castPreviewId);
    m_newNpcDraft.clear();
    rebuildCastChoices();
    return true;
}

void AppController::promoteCastNpc()
{
    if (!m_castActive) return;
    for (int row = 0; row < m_castNpcsDraft.size(); ++row) {
        const QVariantMap npc = m_castNpcsDraft.at(row);
        if (npc.value("id").toString() != m_castPreviewId) continue;
        const QString name = npc.value("title").toString().trimmed();
        if (name.isEmpty()) {
            emit toastRequested(QStringLiteral("请先填写临时角色姓名"));
            return;
        }
        const QString id = newId();
        const QString role = npc.value("role").toString().trimmed();
        m_castProfilesDraft.append({{"id", id}, {"title", name}, {"role", role},
                                    {"subtitle", role}, {"identity", role},
                                    {"tags", QStringLiteral("由临时角色升级")},
                                    {"appearance", npc.value("appearance")},
                                    {"background", npc.value("intro")},
                                    {"body", ""}, {"physique", ""}, {"personality", ""},
                                    {"ability", ""}, {"habits", ""}, {"speech", ""},
                                    {"color", npc.value("color", "#709bc4")}});
        m_castPromotions.insert(m_castPreviewId, id);
        if (m_castSelected.remove(m_castPreviewId)) m_castSelected.insert(id);
        m_castNpcsDraft.removeAt(row);
        m_castPreviewId = id;
        rebuildCastChoices();
        return;
    }
}

void AppController::removeCastChoiceFromChapter()
{
    if (!m_castActive || findById(m_castNpcsDraft, m_castPreviewId).isEmpty()) return;
    m_castSelected.remove(m_castPreviewId);
    rebuildCastChoices();
}

void AppController::setSettingContext(SettingTab tab, const QString &loreId)
{
    if (m_settingTab == tab && m_settingLoreId == loreId) return;
    m_settingTab = tab;
    m_settingLoreId = loreId;
    emit aiContextChanged();
}

void AppController::setOutlineContext(int tier, const QString &volumeId)
{
    if (m_outlineContextTier == tier && m_outlineContextVolumeId == volumeId) return;
    m_outlineContextTier = tier;
    m_outlineContextVolumeId = volumeId;
    emit aiContextChanged();
}

QVariantMap AppController::currentAiContext() const
{
    const QString projectId = m_project.value("id").toString();
    if (projectId.isEmpty()) return {};
    QString kind = QStringLiteral("project");
    QString id = projectId;
    QString label = projectTitle();
    QString content = joinedFields(m_project, {"title", "genre", "theme", "synopsis", "master"});
    QVariantMap point{{"chapterId", "__latest__"}};
    QString positionId;
    const StoryTimeline::Data data = storyData();
    if (m_module == SettingModule) {
        if (m_settingTab == SettingRelationships) {
            label = QStringLiteral("关系图 · %1").arg(projectTitle());
            content += QStringLiteral("\n关系类型数：%1").arg(relationTypes().size());
        } else {
            kind = m_settingTab == SettingCharacters ? QStringLiteral("character") : QStringLiteral("lore");
            const QVariantMap item = m_settingTab == SettingCharacters
                ? characterById(m_selectedCharacterId) : loreById(m_settingLoreId);
            if (item.isEmpty()) return {};
            id = item.value("id").toString();
            label = item.value("title").toString();
            point = {{"chapterId", "__start__"}};
            content = m_settingTab == SettingCharacters
                ? storyCharacterDocument(data, item, point)
                : storyLoreDocument(data, item, point);
        }
    } else if (m_module == OutlineModule) {
        if (m_outlineContextTier == 0) {
            kind = QStringLiteral("fullOutline");
            content = masterOutline();
            label = QStringLiteral("全文大纲 · %1").arg(projectTitle());
        } else if (m_outlineContextTier == 1) {
            const QVariantMap volume = volumeById(m_outlineContextVolumeId);
            if (volume.isEmpty()) return {};
            kind = QStringLiteral("volumeOutline");
            id = volume.value("id").toString();
            label = volume.value("title").toString();
            content = joinedFields(volume, {"title", "body"});
        } else {
            const QVariantMap chapter = chapterById(m_selectedChapterId);
            if (chapter.isEmpty()) return {};
            kind = QStringLiteral("chapterOutline");
            id = m_selectedChapterId;
            label = QStringLiteral("第 %1 章大纲 · %2")
                        .arg(chapter.value("number").toInt()).arg(chapter.value("title").toString());
            const int index = m_chapters.indexOf(id);
            point = index > 0 ? QVariantMap{{"chapterId", m_chapters.itemAt(index - 1).value("id")}}
                              : QVariantMap{{"chapterId", "__start__"}};
            content = chapterContextDocument(data, chapter, point);
        }
    } else if (m_module == ChapterModule || m_module == ReviewModule) {
        const QVariantMap chapter = chapterById(m_selectedChapterId);
        if (chapter.isEmpty()) return {};
        kind = m_module == ReviewModule ? QStringLiteral("reviewChapter")
                                                     : QStringLiteral("chapterBody");
        id = m_selectedChapterId;
        label = QStringLiteral("第 %1 章 · %2")
                    .arg(chapter.value("number").toInt()).arg(chapter.value("title").toString());
        if (kind == QStringLiteral("chapterBody")) {
            point = writingPoint(id);
            positionId = writingPosition();
            for (const QVariant &value : writingPositionOptions())
                if (value.toMap().value("id").toString() == positionId)
                    label += QStringLiteral(" / ") + value.toMap().value("title").toString();
        } else point = {{"chapterId", id}};
        content = chapterContextDocument(data, chapter, point);
        if (kind == QStringLiteral("reviewChapter")) content += '\n' + chapter.value("body").toString();
    }
    return {{"kind", kind}, {"id", id}, {"label", label}, {"text", content},
            {"point", point}, {"positionId", positionId}};
}

QString AppController::aiContextKey(const QVariantMap &context) const
{
    return m_project.value("id").toString() + ':' + context.value("kind").toString()
        + ':' + context.value("id").toString() + ':' + context.value("positionId").toString();
}

QString AppController::aiObjectLabel() const
{
    return currentAiContext().value("label", QStringLiteral("请先选择对象")).toString();
}

QVector<QVariantMap> AppController::buildReferenceItems(const QVariantMap &context) const
{
    QVector<QVariantMap> items;
    if (context.isEmpty()) return items;
    const QString kind = context.value("kind").toString();
    const QString objectId = context.value("id").toString();
    const QVariantMap point = context.value("point").toMap();
    const StoryTimeline::Data data = storyData();
    const QVariantMap currentChapter = (kind == QStringLiteral("chapterOutline")
        || kind == QStringLiteral("chapterBody") || kind == QStringLiteral("reviewChapter"))
        ? chapterById(objectId) : QVariantMap{};
    QStringList cast = idsFrom(currentChapter);
    for (const QVariant &value : currentChapter.value("scenes").toList())
        if (value.toMap().value("id").toString() == point.value("sceneId").toString()) {
            cast.clear();
            for (const QVariant &id : value.toMap().value("castIds").toList()) cast.append(id.toString());
            break;
        }
    const int chapterIndex = m_chapters.indexOf(objectId);
    const auto add = [&items](const QString &type, const QString &id, const QString &label,
                              const QString &body, const QStringList &volumeIds = {},
                              bool defaultSelected = false) {
        if (body.trimmed().isEmpty()) return;
        items.append({{"id", id}, {"title", label}, {"body", body.trimmed()},
                      {"preview", body.simplified().left(120)}, {"kind", type},
                      {"volumeIds", volumeIds}, {"defaultSelected", defaultSelected}});
    };
    for (const QVariantMap &lore : m_lore.items()) {
        if (kind == QStringLiteral("lore") && lore.value("id").toString() == objectId) continue;
        add("lore", "lore:" + lore.value("id").toString(),
            QStringLiteral("世界设定 · ") + lore.value("title").toString(),
            storyLoreDocument(data, lore, point));
    }
    for (const QVariantMap &person : m_characters.items()) {
        const QString id = person.value("id").toString();
        if (kind == QStringLiteral("character") && id == objectId) continue;
        add("character", "char:" + id, QStringLiteral("人物卡 · ")
                + endpointName(data, "character", id, point),
            storyCharacterDocument(data, person, point),
            {}, cast.contains(id));
    }
    if (kind != QStringLiteral("fullOutline"))
        add("outline", "outline:master", QStringLiteral("全文大纲"), masterOutline(), {},
            !currentChapter.isEmpty() || kind == QStringLiteral("volumeOutline"));
    for (const QVariantMap &volume : m_volumes.items()) {
        const QString id = volume.value("id").toString();
        if (kind == QStringLiteral("volumeOutline") && id == objectId) continue;
        add("outline", "volume:" + id, QStringLiteral("卷大纲 · ") + volume.value("title").toString(),
            joinedFields(volume, {"title", "body"}), {id},
            currentChapter.value("volumeId").toString() == id);
    }
    for (int index = 0; index < m_chapters.rowCount(); ++index) {
        const QVariantMap chapter = chapterById(m_chapters.itemAt(index).value("id").toString());
        const QString id = chapter.value("id").toString();
        const QString volumeId = chapter.value("volumeId").toString();
        const QString label = QStringLiteral("第 %1 章 %2")
                                  .arg(chapter.value("number").toInt()).arg(chapter.value("title").toString());
        if (chapterIndex >= 0 && index > chapterIndex) continue;
        if (!(kind == QStringLiteral("chapterOutline") && id == objectId))
            add("outline", "chapter-outline:" + id, QStringLiteral("章节大纲 · ") + label,
                joinedFields(chapter, {"title", "summary", "beats", "cast", "emotion", "dialogue", "focus"}),
                {volumeId}, chapterIndex >= 0 && index == chapterIndex - 1);
        if (chapterIndex < 0 || index < chapterIndex)
            add("body", "chapter-body:" + id, QStringLiteral("章节正文 · ") + label,
                chapter.value("body").toString(), {volumeId},
                kind == QStringLiteral("chapterBody") && index == chapterIndex - 1);
    }
    for (const QVariantMap &npc : m_npcs.items()) {
        const QString id = npc.value("id").toString();
        QStringList volumeIds;
        QStringList chapters;
        for (const QVariantMap &chapter : m_chapters.items()) {
            if (chapterIndex >= 0 && m_chapters.indexOf(chapter.value("id").toString()) > chapterIndex) continue;
            if (!idsFrom(chapter).contains(id)) continue;
            const QString volumeId = chapter.value("volumeId").toString();
            if (!volumeIds.contains(volumeId)) volumeIds.append(volumeId);
            chapters.append(QStringLiteral("第 %1 章 %2").arg(chapter.value("number").toInt())
                            .arg(chapter.value("title").toString()));
        }
        add("npc", "npc:" + id,
            QStringLiteral("临时角色 · %1 / %2 章使用").arg(npc.value("title").toString()).arg(chapters.size()),
            npc.value("title").toString() + QStringLiteral(" · ") + npc.value("role").toString()
                + QStringLiteral("\n介绍：") + npc.value("intro").toString()
                + QStringLiteral("\n描写：") + npc.value("appearance").toString()
                + QStringLiteral("\n出场章节：") + chapters.join(QStringLiteral("、")),
            volumeIds, cast.contains(id));
    }
    return items;
}

QString AppController::referenceText(const QVariantMap &reference,
                                     const QHash<QString, QString> &modes) const
{
    const QString body = reference.value("body").toString();
    if (reference.value("kind").toString() != QStringLiteral("body")
        || modes.value(reference.value("id").toString()) != QStringLiteral("tail")) return body;
    const QStringList paragraphs = body.split(QRegularExpression(QStringLiteral("\\n\\s*\\n")),
                                              Qt::SkipEmptyParts);
    return paragraphs.mid(std::max(qsizetype(0), paragraphs.size() - 3)).join(QStringLiteral("\n\n"));
}

int AppController::referenceTotal(const QVariantMap &context,
                                  const QVector<QVariantMap> &references,
                                  const QSet<QString> &selected,
                                  const QHash<QString, QString> &modes) const
{
    const QString guard = QStringLiteral("项目规则：%1\n文风：%2\n视角：%3")
        .arg(projectRules(), projectStyle(), projectPov());
    int count = textLength(context.value("text").toString()) + textLength(guard);
    for (const QVariantMap &reference : references)
        if (selected.contains(reference.value("id").toString()))
            count += textLength(referenceText(reference, modes));
    return count;
}

QString AppController::aiReferenceSummary() const
{
    const QVariantMap context = currentAiContext();
    if (context.isEmpty()) return QStringLiteral("请先选择对象");
    const QVector<QVariantMap> references = buildReferenceItems(context);
    const QString key = aiContextKey(context);
    const ReferenceSession session = m_referenceSessions.value(key);
    QSet<QString> selected = session.selected;
    if (!session.initialized)
        for (const QVariantMap &reference : references)
            if (reference.value("defaultSelected").toBool())
                selected.insert(reference.value("id").toString());
    int count = 0;
    for (const QVariantMap &reference : references)
        count += selected.contains(reference.value("id").toString());
    return QStringLiteral("已选 %1 / %2 项 · 约 %3 字（含固定上下文）")
        .arg(count).arg(references.size()).arg(referenceTotal(context, references, selected, session.modes));
}

void AppController::requestReferenceDialog()
{
    const QVariantMap context = currentAiContext();
    if (context.isEmpty()) {
        emit toastRequested(QStringLiteral("请先选择 AI 对象"));
        return;
    }
    discardReferenceDialog();
    m_referenceActive = true;
    m_referenceProjectId = m_project.value("id").toString();
    m_referenceContext = context;
    m_referenceContextKey = aiContextKey(context);
    m_referenceItems = buildReferenceItems(context);
    m_referenceFilter = QStringLiteral("all");
    m_referenceSelectedOnly = false;
    m_referenceScope = QStringLiteral("all");
    m_referenceSearch.clear();
    const ReferenceSession session = m_referenceSessions.value(m_referenceContextKey);
    m_referenceSelected = session.selected;
    m_referenceModes = session.modes;
    if (!session.initialized)
        for (const QVariantMap &reference : m_referenceItems)
            if (reference.value("defaultSelected").toBool())
                m_referenceSelected.insert(reference.value("id").toString());
    QSet<QString> available;
    for (const QVariantMap &reference : m_referenceItems)
        available.insert(reference.value("id").toString());
    m_referenceSelected.intersect(available);
    m_referencePreviewId = QStringLiteral("fixed:object");
    rebuildReferenceChoices();
    emit referenceDialogRequested();
}

void AppController::discardReferenceDialog()
{
    if (!m_referenceActive) return;
    m_referenceActive = false;
    m_referenceItems.clear();
    m_referenceSelected.clear();
    m_referenceModes.clear();
    m_referenceChoices.setItems({});
    emit referenceDialogChanged();
}

bool AppController::confirmReferenceDialog()
{
    if (!m_referenceActive || m_referenceProjectId != m_project.value("id").toString()
        || m_referenceContextKey != aiContextKey(currentAiContext())) {
        discardReferenceDialog();
        emit toastRequested(QStringLiteral("AI 对象已变化，资料选择未提交"));
        return false;
    }
    ReferenceSession &session = m_referenceSessions[m_referenceContextKey];
    session.selected = m_referenceSelected;
    session.modes = m_referenceModes;
    session.initialized = true;
    discardReferenceDialog();
    emit aiContextChanged();
    emit toastRequested(QStringLiteral("参考资料已更新"));
    return true;
}

void AppController::rebuildReferenceChoices()
{
    QVector<QVariantMap> rows;
    if (m_referenceActive) {
        for (const QVariantMap &reference : m_referenceItems) {
            const QString id = reference.value("id").toString();
            const QStringList volumes = reference.value("volumeIds").toStringList();
            if (m_referenceScope != QStringLiteral("all") && !volumes.isEmpty()
                && !volumes.contains(m_referenceScope)) continue;
            if (m_referenceFilter != QStringLiteral("all")
                && reference.value("kind").toString() != m_referenceFilter) continue;
            if (m_referenceSelectedOnly && !m_referenceSelected.contains(id)) continue;
            if (!(reference.value("title").toString() + '\n' + reference.value("body").toString())
                     .contains(m_referenceSearch, Qt::CaseInsensitive)) continue;
            QVariantMap row = reference;
            row.insert("selected", m_referenceSelected.contains(id));
            row.insert("previewing", m_referencePreviewId == id);
            rows.append(row);
        }
    }
    m_referenceChoices.setItems(rows);
    emit referenceDialogChanged();
}

QVariantMap AppController::referenceDialog() const
{
    QVariantMap result{{"active", m_referenceActive}, {"filter", m_referenceFilter},
                       {"selectedOnly", m_referenceSelectedOnly},
                       {"scope", m_referenceScope}, {"search", m_referenceSearch},
                       {"visibleCount", m_referenceChoices.rowCount()},
                       {"selectedCount", m_referenceSelected.size()},
                       {"totalCount", m_referenceItems.size()},
                       {"previewId", m_referencePreviewId}};
    if (!m_referenceActive) return result;
    result.insert("objectLabel", m_referenceContext.value("label"));
    result.insert("wordCount", referenceTotal(m_referenceContext, m_referenceItems,
                                               m_referenceSelected, m_referenceModes));
    QVariantList scopes{{QVariantMap{{"id", "all"}, {"label", QStringLiteral("全项目")}}}};
    int scopeIndex = 0;
    for (const QVariantMap &volume : m_volumes.items()) {
        const QString id = volume.value("id").toString();
        scopes.append(QVariantMap{{"id", id}, {"label", volume.value("title").toString()
            + QStringLiteral("及通用资料")}});
        if (m_referenceScope == id) scopeIndex = scopes.size() - 1;
    }
    result.insert("scopes", scopes);
    result.insert("scopeIndex", scopeIndex);
    const QVector<QPair<QString, QString>> types = {
        {"all", QStringLiteral("全部")}, {"selected", QStringLiteral("已选")},
        {"lore", QStringLiteral("世界设定")}, {"character", QStringLiteral("人物卡")},
        {"outline", QStringLiteral("大纲")}, {"body", QStringLiteral("正文")},
        {"npc", QStringLiteral("临时角色")}};
    QVariantList filters;
    for (const auto &[type, label] : types) {
        int count = 0;
        for (const QVariantMap &reference : m_referenceItems) {
            const QStringList volumes = reference.value("volumeIds").toStringList();
            if (m_referenceScope != QStringLiteral("all") && !volumes.isEmpty()
                && !volumes.contains(m_referenceScope)) continue;
            if (type == QStringLiteral("all")
                || (type == QStringLiteral("selected")
                    ? m_referenceSelected.contains(reference.value("id").toString())
                      && (m_referenceFilter == QStringLiteral("all")
                          || reference.value("kind").toString() == m_referenceFilter)
                    : reference.value("kind").toString() == type)) ++count;
        }
        filters.append(QVariantMap{{"id", type}, {"label", label}, {"count", count}});
    }
    result.insert("filters", filters);
    QString previewTitle;
    QString previewText;
    bool body = false;
    if (m_referencePreviewId == QStringLiteral("fixed:object")) {
        previewTitle = QStringLiteral("固定上下文 · ") + m_referenceContext.value("label").toString();
        previewText = m_referenceContext.value("text").toString();
    } else if (m_referencePreviewId == QStringLiteral("fixed:rules")) {
        previewTitle = QStringLiteral("固定上下文 · 项目创作规则");
        previewText = QStringLiteral("项目规则：%1\n文风：%2\n视角：%3")
            .arg(projectRules(), projectStyle(), projectPov());
    } else {
        const QVariantMap reference = findById(m_referenceItems, m_referencePreviewId);
        previewTitle = reference.value("title").toString();
        previewText = referenceText(reference, m_referenceModes);
        body = reference.value("kind").toString() == QStringLiteral("body");
    }
    result.insert("previewTitle", previewTitle);
    result.insert("previewText", previewText);
    result.insert("previewWordCount", textLength(previewText));
    result.insert("previewIsBody", body);
    result.insert("bodyMode", m_referenceModes.value(m_referencePreviewId, QStringLiteral("full")));
    return result;
}

void AppController::setReferenceFilter(const QString &filter)
{
    if (!m_referenceActive || !QStringList{"all", "selected", "lore", "character",
                                                "outline", "body", "npc"}.contains(filter)) return;
    if (filter == QStringLiteral("selected"))
        m_referenceSelectedOnly = !m_referenceSelectedOnly;
    else if (filter == QStringLiteral("all")) {
        m_referenceFilter = filter;
        m_referenceSelectedOnly = false;
    } else {
        m_referenceFilter = filter;
    }
    rebuildReferenceChoices();
}

void AppController::setReferenceScope(const QString &scope)
{
    if (!m_referenceActive) return;
    if (scope != QStringLiteral("all") && m_volumes.indexOf(scope) < 0) return;
    m_referenceScope = scope;
    rebuildReferenceChoices();
}

void AppController::setReferenceSearch(const QString &query)
{
    if (!m_referenceActive || m_referenceSearch == query) return;
    m_referenceSearch = query;
    rebuildReferenceChoices();
}

void AppController::toggleReferenceChoice(const QString &id, bool selected)
{
    if (!m_referenceActive || findById(m_referenceItems, id).isEmpty()) return;
    if (selected) m_referenceSelected.insert(id); else m_referenceSelected.remove(id);
    rebuildReferenceChoices();
}

void AppController::selectAllVisibleReferences()
{
    if (!m_referenceActive) return;
    for (const QVariantMap &reference : m_referenceChoices.items())
        m_referenceSelected.insert(reference.value("id").toString());
    rebuildReferenceChoices();
}

void AppController::clearReferenceChoices()
{
    if (!m_referenceActive) return;
    m_referenceSelected.clear();
    rebuildReferenceChoices();
}

void AppController::previewReferenceChoice(const QString &id)
{
    if (!m_referenceActive) return;
    if (id != QStringLiteral("fixed:object") && id != QStringLiteral("fixed:rules")
        && findById(m_referenceItems, id).isEmpty()) return;
    m_referencePreviewId = id;
    rebuildReferenceChoices();
}

void AppController::setReferenceBodyMode(const QString &mode)
{
    if (!m_referenceActive || !QStringList{"full", "tail"}.contains(mode)) return;
    const QVariantMap reference = findById(m_referenceItems, m_referencePreviewId);
    if (reference.value("kind").toString() != QStringLiteral("body")) return;
    m_referenceModes.insert(m_referencePreviewId, mode);
    emit referenceDialogChanged();
}
