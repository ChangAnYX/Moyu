#include "filteredlistmodel.h"

#include <QFutureWatcher>
#include <QtConcurrent>

FilteredListModel::FilteredListModel(Kind kind, QObject *parent)
    : QSortFilterProxyModel(parent), m_kind(kind)
{
    m_refreshTimer.setSingleShot(true);
    m_refreshTimer.setInterval(70);
    connect(&m_refreshTimer, &QTimer::timeout, this, &FilteredListModel::refresh);
}

void FilteredListModel::setSourceModel(MapListModel *source)
{
    Q_ASSERT(!m_source);
    m_source = source;
    QSortFilterProxyModel::setSourceModel(source);
    connect(source, &QAbstractItemModel::dataChanged, this,
            [this] { scheduleRefresh(); });
    connect(source, &QAbstractItemModel::rowsInserted, this,
            [this] { scheduleRefresh(); });
    connect(source, &QAbstractItemModel::rowsRemoved, this,
            [this] { scheduleRefresh(); });
    connect(source, &QAbstractItemModel::modelReset, this,
            [this] { scheduleRefresh(); });
    scheduleRefresh();
}

void FilteredListModel::setQuery(const QString &query)
{
    const QString normalized = query.trimmed();
    if (m_query == normalized)
        return;
    m_query = normalized;
    scheduleRefresh(true);
}

void FilteredListModel::setCategory(const QString &category)
{
    if (m_category == category)
        return;
    m_category = category;
    scheduleRefresh(true);
}

bool FilteredListModel::filterAcceptsRow(int sourceRow,
                                         const QModelIndex &sourceParent) const
{
    if (!m_source)
        return false;
    if (m_query.isEmpty() && (m_kind == Kind::Character
                              || m_category == QStringLiteral("全部"))) {
        return true;
    }
    if (!m_filterReady)
        return true;

    const QModelIndex index = m_source->index(sourceRow, 0, sourceParent);
    return m_acceptedIds.contains(m_source->data(index, MapListModel::IdRole).toString());
}

QSet<QString> FilteredListModel::matchingIds(const QVector<QVariantMap> &items,
                                              Kind kind, const QString &category,
                                              const QString &query)
{
    QSet<QString> accepted;
    for (const QVariantMap &item : items) {
        if (kind == Kind::Lore && category != QStringLiteral("全部")
            && item.value(QStringLiteral("category")).toString() != category) {
            continue;
        }
        if (!query.isEmpty()) {
            const auto contains = [&item, &query](const char *key) {
                return item.value(QLatin1String(key)).toString()
                    .contains(query, Qt::CaseInsensitive);
            };
            const bool matches = contains("title")
                || (kind == Kind::Lore ? contains("body")
                                      : contains("subtitle") || contains("tags"));
            if (!matches)
                continue;
        }
        accepted.insert(item.value(QStringLiteral("id")).toString());
    }
    return accepted;
}

void FilteredListModel::scheduleRefresh(bool immediate)
{
    ++m_revision;
    if (!m_source)
        return;
    if (m_query.isEmpty() && (m_kind == Kind::Character
                              || m_category == QStringLiteral("全部"))) {
        m_refreshTimer.stop();
        if (m_filterReady) {
            m_filterReady = false;
            m_acceptedIds.clear();
            invalidateFilter();
        }
        return;
    }
    if (immediate && m_source->rowCount() < 128) {
        m_refreshTimer.stop();
        refresh();
    } else {
        m_refreshTimer.start();
    }
}

void FilteredListModel::refresh()
{
    if (!m_source)
        return;

    const quint64 revision = m_revision;
    const QVector<QVariantMap> items = m_source->items();
    const Kind kind = m_kind;
    const QString category = m_category;
    const QString query = m_query;
    if (items.size() < 128) {
        applyResult(revision, matchingIds(items, kind, category, query));
        return;
    }

    auto *watcher = new QFutureWatcher<QSet<QString>>(this);
    connect(watcher, &QFutureWatcher<QSet<QString>>::finished, this,
            [this, watcher, revision] {
        const QSet<QString> result = watcher->result();
        watcher->deleteLater();
        applyResult(revision, result);
    });
    watcher->setFuture(QtConcurrent::run([items, kind, category, query] {
        return matchingIds(items, kind, category, query);
    }));
}

void FilteredListModel::applyResult(quint64 revision,
                                    const QSet<QString> &accepted)
{
    if (revision != m_revision)
        return;
    m_acceptedIds = accepted;
    m_filterReady = true;
    invalidateFilter();
}
