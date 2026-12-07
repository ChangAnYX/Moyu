#pragma once

#include <QObject>
#include <QVariantList>
#include <QVariantMap>

class StoryTimeline final : public QObject
{
    Q_OBJECT

public:
    explicit StoryTimeline(QObject *parent = nullptr) : QObject(parent) {}

    Q_INVOKABLE QVariantMap characterState(const QVariantMap &persona,
                                           const QVariantList &events,
                                           const QVariantMap &point) const;
    Q_INVOKABLE QVariantMap characterProgression(const QVariantMap &persona,
                                                 const QVariantList &events,
                                                 const QVariantList &relations) const;
    Q_INVOKABLE QVariantMap loreState(const QVariantMap &lore,
                                      const QVariantList &events,
                                      const QVariantMap &point) const;
    Q_INVOKABLE QVariantMap relationState(const QVariantMap &relation,
                                          const QVariantList &events,
                                          const QVariantMap &point) const;

private:
    static int eventLimit(const QVariantList &events, const QVariantMap &point);
    static QVariantMap source(const QVariantMap &event);
    static QVariantMap initialCharacter(const QVariantMap &persona);
    static QVariantMap applyCharacter(QVariantMap state, const QString &id,
                                      const QVariantMap &event);
};
