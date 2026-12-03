#include "appcontroller.h"

#include <QDateTime>
#include <QJsonDocument>
#include <QSettings>
#include <QUuid>
#include <algorithm>

namespace {
QStringList ideaTags(const QVariant &value)
{
    QStringList tags;
    const QStringList source = value.metaType().id() == QMetaType::QString
        ? value.toString().split(QRegularExpression(QStringLiteral("[,，、]")))
        : value.toStringList();
    for (const QString &entry : source) {
        const QString tag = entry.trimmed();
        if (!tag.isEmpty() && !tags.contains(tag)) tags.append(tag);
    }
    return tags;
}

void addKnown(QSet<QString> &ids, const QString &id, const QSet<QString> &known)
{
    if (known.contains(id)) ids.insert(id);
}
}

void AppController::loadIdeas()
{
    const QSettings settings;
    const QJsonDocument document = QJsonDocument::fromJson(settings.value("ideas/entries").toByteArray());
    if (m_databaseMode) {
        bool imported = true;
        if (!document.isNull()) {
            for (const QVariant &entry : document.toVariant().toList()) {
                const QVariantMap old = entry.toMap();
                const QString id = m_store.ideas().createIdeaWithTags(
                    {{"project_id", old.value("projectId")}, {"title", old.value("title")},
                     {"content", old.value("content")}, {"type_code", old.value("type")},
                     {"status_code", old.value("status")}}, ideaTags(old.value("tags")));
                if (id.isEmpty()) { imported = false; break; }
            }
        }
        if (imported && !document.isNull()) {
            QSettings writableSettings;
            writableSettings.remove("ideas/entries");
            writableSettings.sync();
        }
        if (!imported) qWarning() << "SQLite idea import failed:" << m_store.error();
        m_ideas.clear();
        for (QVariantMap row : m_store.ideas().ideas()) {
            row.insert("projectId", row.value("project_id"));
            row.insert("type", row.value("type_code"));
            row.insert("status", row.value("status_code"));
            row.insert("createdAt", row.value("created_at_ms"));
            row.insert("updatedAt", row.value("updated_at_ms"));
            QStringList tags;
            for (const QVariantMap &tag : m_store.ideas().tags(row.value("id").toString()))
                tags.append(tag.value("tag").toString());
            row.insert("tags", tags);
            m_ideas.append(row);
        }
        emit ideasChanged();
        return;
    }
    m_ideas.clear();
    for (const QVariant &value : document.toVariant().toList()) {
        const QVariantMap idea = value.toMap();
        if (!idea.value("id").toString().isEmpty()) m_ideas.append(idea);
    }
    emit ideasChanged();
}

void AppController::persistIdeas() const
{
    QVariantList entries;
    for (const QVariantMap &idea : m_ideas) entries.append(idea);
    QSettings settings;
    settings.setValue("ideas/entries", QJsonDocument::fromVariant(entries).toJson(QJsonDocument::Compact));
    settings.sync();
}

QVariantList AppController::ideas() const
{
    QVector<QVariantMap> sorted = m_ideas;
    std::sort(sorted.begin(), sorted.end(), [](const QVariantMap &left, const QVariantMap &right) {
        return left.value("updatedAt", left.value("createdAt")).toLongLong()
            > right.value("updatedAt", right.value("createdAt")).toLongLong();
    });
    QVariantList result;
    for (const QVariantMap &idea : sorted) result.append(idea);
    return result;
}

QVariantMap AppController::ideaById(const QString &id) const
{
    for (const QVariantMap &idea : m_ideas)
        if (idea.value("id").toString() == id) return idea;
    return {};
}

QString AppController::saveIdea(const QVariantMap &values)
{
    const QString content = values.value("content").toString().trimmed();
    QString title = values.value("title").toString().trimmed();
    if (content.isEmpty() && title.isEmpty()) {
        emit toastRequested(QStringLiteral("先写下灵感内容或标题"));
        return {};
    }
    if (title.isEmpty()) title = content.left(32);
    const QStringList types{QStringLiteral("情节"), QStringLiteral("人物"),
        QStringLiteral("世界设定"), QStringLiteral("场景"), QStringLiteral("对白"),
        QStringLiteral("主题"), QStringLiteral("资料"), QStringLiteral("其他")};
    const QStringList statuses{QStringLiteral("待整理"), QStringLiteral("已采用"), QStringLiteral("暂存")};
    const QString requestedId = values.value("id").toString();
    int index = -1;
    for (int i = 0; i < m_ideas.size(); ++i)
        if (m_ideas.at(i).value("id").toString() == requestedId) { index = i; break; }
    QVariantMap idea = index >= 0 ? m_ideas.at(index) : QVariantMap{};
    const QString type = values.value("type").toString();
    const QString status = values.value("status").toString();
    idea.insert("title", title);
    idea.insert("content", content);
    idea.insert("type", types.contains(type) ? type : QStringLiteral("其他"));
    idea.insert("status", statuses.contains(status) ? status : QStringLiteral("待整理"));
    idea.insert("tags", ideaTags(values.value("tags")));
    if (m_databaseMode) {
        const QVariantMap fields{{"title", idea.value("title")}, {"content", idea.value("content")},
            {"type_code", idea.value("type")}, {"status_code", idea.value("status")}};
        const QString id = index < 0
            ? m_store.ideas().createIdeaWithTags(fields, idea.value("tags").toStringList())
            : requestedId;
        const bool saved = index < 0 ? !id.isEmpty()
            : m_store.ideas().updateIdea(id, fields)
              && m_store.ideas().setTags(id, idea.value("tags").toStringList());
        if (!saved) {
            emit toastRequested(QStringLiteral("保存灵感失败：") + m_store.error());
            return {};
        }
        idea.insert("id", id);
        idea.insert("createdAt", index < 0 ? QDateTime::currentMSecsSinceEpoch()
                                            : m_ideas.at(index).value("createdAt"));
        idea.insert("updatedAt", QDateTime::currentMSecsSinceEpoch());
        if (index < 0) m_ideas.append(idea);
        else m_ideas[index] = idea;
        emit ideasChanged();
        emit toastRequested(index < 0 ? QStringLiteral("灵感已记录") : QStringLiteral("灵感已更新"));
        return id;
    }
    const qint64 now = QDateTime::currentMSecsSinceEpoch();
    if (index < 0) {
        idea.insert("id", QUuid::createUuid().toString(QUuid::WithoutBraces));
        idea.insert("createdAt", now);
    }
    idea.insert("updatedAt", now);
    if (index < 0) m_ideas.append(idea);
    else m_ideas[index] = idea;
    persistIdeas();
    emit ideasChanged();
    emit toastRequested(index < 0 ? QStringLiteral("灵感已记录") : QStringLiteral("灵感已更新"));
    return idea.value("id").toString();
}

bool AppController::removeIdea(const QString &id)
{
    for (int i = 0; i < m_ideas.size(); ++i) {
        if (m_ideas.at(i).value("id").toString() != id) continue;
        if (m_databaseMode && !m_store.ideas().deleteIdea(id)) {
            emit toastRequested(QStringLiteral("删除灵感失败：") + m_store.error());
            return false;
        }
        m_ideas.removeAt(i);
        if (!m_databaseMode) persistIdeas();
        emit ideasChanged();
        emit toastRequested(QStringLiteral("灵感已删除"));
        return true;
    }
    return false;
}

QVariantMap AppController::dashboardData() const
{
    QVector<QVariantMap> chapters = m_chapters.items();
    std::sort(chapters.begin(), chapters.end(), [](const QVariantMap &a, const QVariantMap &b) {
        return a.value("number").toInt() < b.value("number").toInt();
    });
    QVariantList people;
    QSet<QString> known;
    for (const QVariantMap &person : m_characters.items()) {
        people.append(person);
        known.insert(person.value("id").toString());
    }
    for (const QVariantMap &person : m_npcs.items()) {
        people.append(person);
        known.insert(person.value("id").toString());
    }
    QVariantList facts;
    int sceneCount = 0;
    int eventCount = 0;
    int crossingCount = 0;
    int changedChapters = 0;
    for (const QVariantMap &chapter : chapters) {
        const QVariantList scenes = chapter.value("scenes").toList();
        sceneCount += scenes.size();
        QSet<QString> castIds;
        for (const QVariant &id : chapter.value("castIds").toList()) addKnown(castIds, id.toString(), known);
        for (const QVariant &sceneValue : scenes)
            for (const QVariant &id : sceneValue.toMap().value("castIds").toList())
                addKnown(castIds, id.toString(), known);
        QVariantList events;
        QSet<QString> changedIds;
        int relationCount = 0;
        int loreCount = 0;
        int compoundCount = 0;
        for (const QVariant &eventValue : chapter.value("events").toList()) {
            QVariantMap event = eventValue.toMap();
            const QVariantList effects = event.value("effects").toList();
            QSet<QString> subjects;
            bool relation = false;
            bool lore = false;
            for (const QVariant &effectValue : effects) {
                const QVariantMap effect = effectValue.toMap();
                const QString type = effect.value("type").toString();
                addKnown(subjects, effect.value("charId").toString(), known);
                addKnown(subjects, effect.value("subjectId").toString(), known);
                addKnown(subjects, effect.value("toCharId").toString(), known);
                if (type == QLatin1String("relation")) {
                    relation = true;
                    for (const QVariantMap &item : m_relations) {
                        if (item.value("id") != effect.value("relationId")) continue;
                        addKnown(subjects, item.value("from").toString(), known);
                        addKnown(subjects, item.value("to").toString(), known);
                        break;
                    }
                }
                if (type == QLatin1String("lore")) lore = true;
            }
            if (relation) ++relationCount;
            if (lore) ++loreCount;
            if (effects.size() > 1) ++compoundCount;
            changedIds.unite(subjects);
            event.insert("subjectIds", QStringList(subjects.begin(), subjects.end()));
            event.insert("chapterId", chapter.value("id"));
            event.insert("chapterNumber", chapter.value("number"));
            event.insert("chapterTitle", chapter.value("title"));
            events.append(event);
        }
        const bool crossing = changedIds.size() > 1 || compoundCount > 0;
        if (crossing) ++crossingCount;
        if (!events.isEmpty()) ++changedChapters;
        eventCount += events.size();
        QVariantList cast, changed;
        for (const QString &id : castIds) cast.append(id);
        for (const QString &id : changedIds) changed.append(id);
        facts.append(QVariantMap{{"id", chapter.value("id")}, {"number", chapter.value("number")},
            {"title", chapter.value("title")}, {"castIds", cast}, {"events", events},
            {"changedIds", changed}, {"relations", relationCount}, {"lore", loreCount},
            {"compound", compoundCount}, {"crossing", crossing}});
    }
    return {{"people", people}, {"chapters", facts}, {"sceneCount", sceneCount},
        {"eventCount", eventCount}, {"crossingCount", crossingCount},
        {"changedChapters", changedChapters}, {"volumeCount", m_volumes.rowCount()},
        {"npcCount", m_npcs.rowCount()}};
}
