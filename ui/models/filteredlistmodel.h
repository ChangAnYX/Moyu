#pragma once

#include <QSet>
#include <QSortFilterProxyModel>
#include <QTimer>
#include <QtGlobal>

#include "listmodel.h"

class FilteredListModel final : public QSortFilterProxyModel
{
    Q_OBJECT
public:
    enum class Kind { Lore, Character };

    explicit FilteredListModel(Kind kind, QObject *parent = nullptr);

    void setSourceModel(MapListModel *source);
    void setQuery(const QString &query);
    void setCategory(const QString &category);

protected:
    bool filterAcceptsRow(int sourceRow, const QModelIndex &sourceParent) const override;

private:
    static QSet<QString> matchingIds(const QVector<QVariantMap> &items, Kind kind,
                                     const QString &category, const QString &query);
    void scheduleRefresh(bool immediate = false);
    void refresh();
    void applyResult(quint64 revision, const QSet<QString> &accepted);

    Kind m_kind;
    MapListModel *m_source = nullptr;
    QTimer m_refreshTimer;
    QString m_query;
    QString m_category = QStringLiteral("全部");
    QSet<QString> m_acceptedIds;
    quint64 m_revision = 0;
    bool m_filterReady = false;
};
