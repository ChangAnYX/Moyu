#pragma once

#include <QVariantList>
#include <QVariantMap>
#include <QVector>

// Story state is derived from the starting dossiers and confirmed events.
// This class deliberately owns no cache or UI selection state.
class StoryTimeline
{
public:
    struct Data {
        QVector<QVariantMap> chapters;
        QVector<QVariantMap> characters;
        QVector<QVariantMap> lore;
        QVector<QVariantMap> relations;
        QVector<QVariantMap> items;
    };

    static QVariantList orderedEvents(const Data &data, const QVariantMap &point);
    static QVariantMap character(const Data &data, const QString &id, const QVariantMap &point);
    static QVariantMap characterProgression(const Data &data, const QString &id);
    static QVariantMap lore(const Data &data, const QString &id, const QVariantMap &point);
    static QVariantMap relation(const Data &data, const QString &id, const QVariantMap &point);
    static QVariantMap item(const Data &data, const QString &id, const QVariantMap &point);
    static QVariantMap preview(const Data &data, const QString &chapterId, const QVariantMap &draft);
    static bool affects(const Data &data, const QVariantMap &event,
                        const QString &type, const QString &id);
};
