#include "appcontroller.h"

#include <algorithm>

namespace {
void addKnown(QSet<QString> &ids, const QString &id, const QSet<QString> &known)
{
    if (known.contains(id)) ids.insert(id);
}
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
