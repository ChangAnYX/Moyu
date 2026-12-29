#pragma once

#include "service/store/base/IRepository.h"

#include <QHash>
#include <QMap>
#include <QSqlQuery>
#include <QStringList>
#include <QVariantList>
#include <QVariantMap>
#include <QVector>

#include <optional>

class RepositoryRuntime;
class GenericRepository final : public IRepository
{
public:
    struct FieldRule {
        QString label;
        bool readable = false;
        bool creatable = false;
        bool updatable = false;
        bool filterable = false;
        bool sortable = false;
    };

    struct EntityConfig {
        QString table;
        QString scopeField;
        QMap<QString, FieldRule> fields;
        bool allowCreate = false;
        bool allowArchive = false;
        bool allowDelete = false;
    };

    enum class FilterOp { Equal, NotEqual, Contains, GreaterThan, GreaterOrEqual,
                          LessThan, LessOrEqual, IsNull, In };
    struct Filter {
        QString field;
        FilterOp op = FilterOp::Equal;
        QVariant value;
    };
    struct Sort {
        QString field;
        Qt::SortOrder order = Qt::AscendingOrder;
    };
    struct ListQuery {
        QVariantMap scope;
        QVector<Filter> filters;
        QVector<Sort> sort;
        QStringList fields;
        int limit = 50;
        int offset = 0;
    };
    struct ListResult {
        QVector<QVariantMap> rows;
        qint64 total = -1;
    };

    explicit GenericRepository(RepositoryRuntime &runtime);

    void registerEntity(const QString &name, const EntityConfig &config);

    QStringList registeredTable() const;
    QVariantMap describe(const QString &entity) const;

    ListResult list(const QString &entity, const ListQuery &request);

    std::optional<QVariantMap> get(const QString &entity, const QString &id,
                                   const QVariantMap &scope = {});

    QVariantMap create(const QString &entity, const QVariantMap &fields,
                       const QVariantMap &scope = {});

    std::optional<QVariantMap> update(const QString &entity, const QString &id,
                                      const QVariantMap &fields,
                                      const QVariantMap &scope = {});

    bool setArchived(const QString &entity, const QString &id, bool archived,
                     const QVariantMap &scope = {});

    bool remove(const QString &entity, const QString &id, const QVariantMap &scope = {});

private:
    struct Column {
        QString type;
        bool nullable = true;
        bool primaryKey = false;
        bool hasDefault = false;
    };
    struct Entity {
        EntityConfig config;
        QMap<QString, Column> columns;
        QStringList columnOrder;
    };

    const Entity &registered(const QString &name) const;
    static QStringList readableColumns(const Entity &entity);
    static QString quoted(const QString &identifier);
    static QString scopeClause(const Entity &entity, const QVariantMap &scope,
                               QVariantList &bindings);
    static QVariantMap recordMap(const QSqlQuery &query);
    QSqlQuery checkedQuery(const QString &sql, const QVariantList &bindings = {});

    QHash<QString, Entity> m_entities;
};
