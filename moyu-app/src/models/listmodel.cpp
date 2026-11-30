#include "listmodel.h"

MapListModel::MapListModel(QObject *parent) : QAbstractListModel(parent) {}

int MapListModel::rowCount(const QModelIndex &parent) const
{
    return parent.isValid() ? 0 : m_items.size();
}

QVariant MapListModel::data(const QModelIndex &index, int role) const
{
    if (!index.isValid() || index.row() < 0 || index.row() >= m_items.size())
        return {};

    const QVariantMap &item = m_items.at(index.row());
    switch (role) {
    case IdRole: return item.value(QStringLiteral("id"));
    case TitleRole: return item.value(QStringLiteral("title"));
    case SubtitleRole: return item.value(QStringLiteral("subtitle"));
    case BodyRole: return item.value(QStringLiteral("body"));
    case StatusRole: return item.value(QStringLiteral("status"));
    case MetaRole: return item.value(QStringLiteral("meta"));
    case ColorRole: return item.value(QStringLiteral("color"));
    case KindRole: return item.value(QStringLiteral("kind"));
    case VolumeRole: return item.value(QStringLiteral("volume"));
    case NumberRole: return item.value(QStringLiteral("number"));
    case RecordRole: return item;
    default: return {};
    }
}

QHash<int, QByteArray> MapListModel::roleNames() const
{
    return {{IdRole, "itemId"}, {TitleRole, "title"}, {SubtitleRole, "subtitle"},
            {BodyRole, "body"}, {StatusRole, "status"}, {MetaRole, "meta"},
            {ColorRole, "accentColor"}, {KindRole, "kind"}, {VolumeRole, "volume"},
            {NumberRole, "number"}, {RecordRole, "record"}};
}

void MapListModel::setItems(const QVector<QVariantMap> &items)
{
    if (m_items == items)
        return;

    int prefix = 0;
    while (prefix < m_items.size() && prefix < items.size()
           && m_items.at(prefix).value(QStringLiteral("id"))
                  == items.at(prefix).value(QStringLiteral("id"))) {
        ++prefix;
    }

    int suffix = 0;
    while (suffix < m_items.size() - prefix && suffix < items.size() - prefix
           && m_items.at(m_items.size() - 1 - suffix).value(QStringLiteral("id"))
                  == items.at(items.size() - 1 - suffix).value(QStringLiteral("id"))) {
        ++suffix;
    }

    const int removed = m_items.size() - prefix - suffix;
    if (removed > 0) {
        beginRemoveRows({}, prefix, prefix + removed - 1);
        m_items.remove(prefix, removed);
        endRemoveRows();
    }

    const int inserted = items.size() - prefix - suffix;
    if (inserted > 0) {
        beginInsertRows({}, prefix, prefix + inserted - 1);
        for (int offset = 0; offset < inserted; ++offset)
            m_items.insert(prefix + offset, items.at(prefix + offset));
        endInsertRows();
    }

    for (int row = 0; row < items.size(); ++row) {
        if (m_items.at(row) == items.at(row))
            continue;
        m_items[row] = items.at(row);
        emit dataChanged(index(row), index(row));
    }
}

QVector<QVariantMap> MapListModel::items() const
{
    return m_items;
}

void MapListModel::appendItem(const QVariantMap &item)
{
    const int row = m_items.size();
    beginInsertRows({}, row, row);
    m_items.append(item);
    endInsertRows();
}

void MapListModel::prependItem(const QVariantMap &item)
{
    beginInsertRows({}, 0, 0);
    m_items.prepend(item);
    endInsertRows();
}

bool MapListModel::removeItem(const QString &id)
{
    const int row = indexOf(id);
    if (row < 0)
        return false;
    beginRemoveRows({}, row, row);
    m_items.removeAt(row);
    endRemoveRows();
    return true;
}

QVariantMap MapListModel::itemAt(int row) const
{
    return row >= 0 && row < m_items.size() ? m_items.at(row) : QVariantMap{};
}

void MapListModel::setItemValue(const QString &id, const QString &key,
                                const QVariant &value)
{
    const int row = indexOf(id);
    if (row < 0 || m_items[row].value(key) == value)
        return;

    m_items[row][key] = value;
    QVector<int> changedRoles;
    if (key == QStringLiteral("title")) changedRoles << TitleRole;
    else if (key == QStringLiteral("subtitle")) changedRoles << SubtitleRole;
    else if (key == QStringLiteral("body")) changedRoles << BodyRole;
    else if (key == QStringLiteral("status")) changedRoles << StatusRole;
    else if (key == QStringLiteral("meta")) changedRoles << MetaRole;
    else if (key == QStringLiteral("volume")) changedRoles << VolumeRole;
    else if (key == QStringLiteral("number")) changedRoles << NumberRole;
    else if (key == QStringLiteral("kind")) changedRoles << KindRole;
    else if (key == QStringLiteral("color")) changedRoles << ColorRole;
    changedRoles << RecordRole;
    emit dataChanged(index(row), index(row), changedRoles);
}

int MapListModel::indexOf(const QString &id) const
{
    for (int row = 0; row < m_items.size(); ++row) {
        if (m_items.at(row).value(QStringLiteral("id")).toString() == id)
            return row;
    }
    return -1;
}
