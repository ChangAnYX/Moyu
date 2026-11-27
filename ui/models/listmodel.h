#pragma once

#include <QAbstractListModel>
#include <QHash>
#include <QVariantMap>
#include <QVector>

class MapListModel final : public QAbstractListModel
{
    Q_OBJECT
public:
    enum Roles {
        IdRole = Qt::UserRole + 1,
        TitleRole,
        SubtitleRole,
        BodyRole,
        StatusRole,
        MetaRole,
        ColorRole,
        KindRole,
        VolumeRole,
        NumberRole,
        RecordRole
    };

    explicit MapListModel(QObject *parent = nullptr);

    int rowCount(const QModelIndex &parent = {}) const override;
    QVariant data(const QModelIndex &index, int role) const override;
    QHash<int, QByteArray> roleNames() const override;

    void setItems(const QVector<QVariantMap> &items);
    QVector<QVariantMap> items() const;
    void appendItem(const QVariantMap &item);
    void prependItem(const QVariantMap &item);
    bool removeItem(const QString &id);
    QVariantMap itemAt(int row) const;
    void setItemValue(const QString &id, const QString &key, const QVariant &value);
    int indexOf(const QString &id) const;

private:
    QVector<QVariantMap> m_items;
};
