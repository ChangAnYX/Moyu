#include "GenericRepository.h"
#include "service/store/runtime/RepositoryRuntime.h"

#include <QDateTime>
#include <QRegularExpression>
#include <QSqlRecord>
#include <QUuid>

#include <stdexcept>

namespace {
void require(bool condition, const char *message)
{
    if (!condition) throw std::invalid_argument(message);
}

QString placeholders(int count)
{
    QStringList values;
    for (int i = 0; i < count; ++i) values.append(QStringLiteral("?"));
    return values.join(QLatin1Char(','));
}

QString escapedLike(QString value)
{
    value.replace(QLatin1Char('\\'), QStringLiteral("\\\\"));
    value.replace(QLatin1Char('%'), QStringLiteral("\\%"));
    value.replace(QLatin1Char('_'), QStringLiteral("\\_"));
    return value;
}
}

GenericRepository::GenericRepository(RepositoryRuntime &runtime)
    : IRepository(runtime) {}

QString GenericRepository::quoted(const QString &identifier)
{
    static const QRegularExpression valid(QStringLiteral("^[A-Za-z_][A-Za-z_0-9]*$"));
    require(valid.match(identifier).hasMatch(), "Invalid SQL identifier");
    return QLatin1Char('"') + identifier + QLatin1Char('"');
}

QSqlQuery GenericRepository::checkedQuery(const QString &sql, const QVariantList &bindings)
{
    QSqlQuery query = connect().query(sql, bindings);
    if (!query.isActive()) throw std::runtime_error(connect().error().toStdString());
    return query;
}

const GenericRepository::Entity &GenericRepository::registered(const QString &name) const
{
    const auto it = m_entities.constFind(name);
    require(it != m_entities.cend(), "Unregistered entity");
    return it.value();
}

void GenericRepository::registerEntity(const QString &name, const EntityConfig &config)
{
    quoted(name);
    quoted(config.table);
    require(!m_entities.contains(name), "Entity is already registered");

    auto table = checkedQuery(QStringLiteral(
        "SELECT 1 FROM sqlite_schema WHERE type='table' AND name=? LIMIT 1"), {config.table});
    require(table.next(), "Entity table does not exist");
    table.finish();

    Entity entity;
    entity.config = config;
    auto schema = checkedQuery(QStringLiteral("PRAGMA table_xinfo(%1)").arg(quoted(config.table)));
    while (schema.next()) {
        if (schema.value(6).toInt() != 0) continue;
        const QString field = schema.value(1).toString();
        quoted(field);
        entity.columns.insert(field, {schema.value(2).toString(),
                                      !schema.value(3).toBool(), schema.value(5).toBool(),
                                      !schema.value(4).isNull()});
        entity.columnOrder.append(field);
    }
    require(entity.columns.contains(QStringLiteral("id"))
                && entity.columns.value(QStringLiteral("id")).primaryKey,
            "Entity must have an id primary key");

    for (auto it = config.fields.cbegin(); it != config.fields.cend(); ++it)
        require(entity.columns.contains(it.key()), "Configured field does not exist");
    require(config.fields.value(QStringLiteral("id")).readable,
            "Entity id must be readable");
    for (auto it = config.fields.cbegin(); it != config.fields.cend(); ++it)
        require(it.value().readable || (!it.value().creatable && !it.value().updatable
                                       && !it.value().filterable && !it.value().sortable),
                "Configured field permissions require readability");
    if (!config.allowCreate)
        for (auto it = config.fields.cbegin(); it != config.fields.cend(); ++it)
            require(!it.value().creatable, "Non-creatable entity has creatable fields");
    if (!config.scopeField.isEmpty())
        require(entity.columns.contains(config.scopeField), "Scope field does not exist");
    if (config.allowArchive)
        require(entity.columns.contains(QStringLiteral("is_archive"))
                    && entity.columns.contains(QStringLiteral("archived_at_ms")),
                "Archiving requires archive columns");
    for (auto it = config.fields.cbegin(); it != config.fields.cend(); ++it) {
        if (!it.value().creatable && !it.value().updatable) continue;
        const QString &field = it.key();
        require(field != QLatin1String("id") && field != config.scopeField
                    && field != QLatin1String("created_at_ms")
                    && field != QLatin1String("updated_at_ms")
                    && field != QLatin1String("is_archive")
                    && field != QLatin1String("archived_at_ms"),
                "Managed field cannot be writable");
    }
    m_entities.insert(name, std::move(entity));
}

QStringList GenericRepository::registeredTable() const
{
    QStringList names = m_entities.keys();
    names.sort();
    return names;
}

QStringList GenericRepository::readableColumns(const Entity &entity)
{
    QStringList fields;
    for (const QString &field : entity.columnOrder)
        if (entity.config.fields.value(field).readable) fields.append(field);
    return fields;
}

QVariantMap GenericRepository::describe(const QString &name) const
{
    const Entity &entity = registered(name);
    QVariantList fields;
    for (const QString &field : entity.columnOrder) {
        if (!entity.config.fields.value(field).readable) continue;
        const Column &column = entity.columns[field];
        const FieldRule rule = entity.config.fields.value(field);
        fields.append(QVariantMap{
            {QStringLiteral("name"), field},
            {QStringLiteral("label"), rule.label.isEmpty() ? field : rule.label},
            {QStringLiteral("type"), column.type},
            {QStringLiteral("nullable"), column.nullable},
            {QStringLiteral("primaryKey"), column.primaryKey},
            {QStringLiteral("requiredOnCreate"), entity.config.allowCreate
                && !column.nullable && !column.hasDefault
                && field != QLatin1String("id")
                && field != entity.config.scopeField
                && field != QLatin1String("created_at_ms")
                && field != QLatin1String("updated_at_ms")},
            {QStringLiteral("readable"), rule.readable},
            {QStringLiteral("creatable"), rule.creatable},
            {QStringLiteral("updatable"), rule.updatable},
            {QStringLiteral("filterable"), rule.filterable},
            {QStringLiteral("sortable"), rule.sortable}
        });
    }
    return {{QStringLiteral("name"), name}, {QStringLiteral("table"), entity.config.table},
            {QStringLiteral("scopeField"), entity.config.scopeField},
            {QStringLiteral("allowCreate"), entity.config.allowCreate},
            {QStringLiteral("allowArchive"), entity.config.allowArchive},
            {QStringLiteral("allowDelete"), entity.config.allowDelete},
            {QStringLiteral("fields"), fields}};
}

QString GenericRepository::scopeClause(const Entity &entity, const QVariantMap &scope,
                                       QVariantList &bindings)
{
    if (entity.config.scopeField.isEmpty()) {
        require(scope.isEmpty(), "Entity does not accept a scope");
        return {};
    }
    require(scope.size() == 1 && scope.contains(entity.config.scopeField),
            "Entity scope is required");
    const QVariant value = scope.value(entity.config.scopeField);
    if (value.isNull()) {
        require(entity.columns[entity.config.scopeField].nullable, "Scope cannot be null");
        return quoted(entity.config.scopeField) + QStringLiteral(" IS NULL");
    }
    bindings.append(value);
    return quoted(entity.config.scopeField) + QStringLiteral("=?");
}

QVariantMap GenericRepository::recordMap(const QSqlQuery &query)
{
    QVariantMap result;
    const QSqlRecord record = query.record();
    for (int i = 0; i < record.count(); ++i)
        result.insert(record.fieldName(i), query.value(i));
    return result;
}

GenericRepository::ListResult GenericRepository::list(const QString &name,
                                                       const ListQuery &request)
{
    const Entity &entity = registered(name);
    require(request.limit > 0 && request.limit <= 200 && request.offset >= 0,
            "Invalid pagination");
    QVariantList bindings;
    QStringList clauses;
    const QString scoped = scopeClause(entity, request.scope, bindings);
    if (!scoped.isEmpty()) clauses.append(scoped);

    bool hasArchiveFilter = false;
    for (const Filter &filter : request.filters) {
        require(entity.config.fields.value(filter.field).filterable, "Field is not filterable");
        if (filter.field == QLatin1String("is_archive")) hasArchiveFilter = true;
        const QString field = quoted(filter.field);
        switch (filter.op) {
        case FilterOp::Equal:
        case FilterOp::NotEqual:
            if (filter.value.isNull()) {
                clauses.append(field + (filter.op == FilterOp::Equal
                    ? QStringLiteral(" IS NULL") : QStringLiteral(" IS NOT NULL")));
            } else {
                clauses.append(field + (filter.op == FilterOp::Equal
                    ? QStringLiteral("=?") : QStringLiteral("<>?")));
                bindings.append(filter.value);
            }
            break;
        case FilterOp::Contains:
            require(!filter.value.isNull()
                        && entity.columns[filter.field].type.compare(QLatin1String("TEXT"),
                                                                      Qt::CaseInsensitive) == 0,
                    "Contains requires a text field and value");
            clauses.append(field + QStringLiteral(" LIKE ? ESCAPE '\\'"));
            bindings.append(QLatin1Char('%') + escapedLike(filter.value.toString()) + QLatin1Char('%'));
            break;
        case FilterOp::GreaterThan:
        case FilterOp::GreaterOrEqual:
        case FilterOp::LessThan:
        case FilterOp::LessOrEqual: {
            require(!filter.value.isNull(), "Comparison value is required");
            const char *op = filter.op == FilterOp::GreaterThan ? ">"
                : filter.op == FilterOp::GreaterOrEqual ? ">="
                : filter.op == FilterOp::LessThan ? "<" : "<=";
            clauses.append(field + QLatin1String(op) + QLatin1Char('?'));
            bindings.append(filter.value);
            break;
        }
        case FilterOp::IsNull:
            clauses.append(field + QStringLiteral(" IS NULL"));
            break;
        case FilterOp::In: {
            const QVariantList values = filter.value.toList();
            require(values.size() <= 100, "Too many IN values");
            if (values.isEmpty()) { clauses.append(QStringLiteral("0=1")); break; }
            for (const QVariant &value : values)
                require(!value.isNull(), "IN values cannot be null");
            clauses.append(field + QStringLiteral(" IN (%1)").arg(placeholders(values.size())));
            for (const QVariant &value : values) bindings.append(value);
            break;
        }
        }
    }
    if (entity.columns.contains(QStringLiteral("is_archive")) && !hasArchiveFilter)
        clauses.append(QStringLiteral("\"is_archive\"=0"));

    const QString where = clauses.isEmpty() ? QString()
        : QStringLiteral(" WHERE ") + clauses.join(QStringLiteral(" AND "));
    ListResult result;
    auto count = checkedQuery(QStringLiteral("SELECT COUNT(*) FROM %1%2")
                                  .arg(quoted(entity.config.table), where), bindings);
    if (!count.next()) throw std::runtime_error("Count query returned no row");
    result.total = count.value(0).toLongLong();

    QStringList selection = request.fields;
    if (selection.isEmpty()) selection = readableColumns(entity);
    for (const QString &field : selection)
        require(entity.config.fields.value(field).readable, "Field is not readable");
    if (!selection.contains(QStringLiteral("id"))) selection.prepend(QStringLiteral("id"));
    QStringList quotedSelection;
    for (const QString &field : selection) quotedSelection.append(quoted(field));

    QStringList order;
    require(request.sort.size() <= 4, "Too many sort fields");
    for (const Sort &sort : request.sort) {
        require(entity.config.fields.value(sort.field).sortable, "Sort field is not sortable");
        order.append(quoted(sort.field) + (sort.order == Qt::DescendingOrder
                       ? QStringLiteral(" DESC") : QStringLiteral(" ASC")));
    }
    if (!request.sort.isEmpty()) {
        bool hasId = false;
        for (const Sort &sort : request.sort) hasId |= sort.field == QLatin1String("id");
        if (!hasId) order.append(QStringLiteral("\"id\" ASC"));
    } else {
        order.append(QStringLiteral("\"id\" ASC"));
    }
    QVariantList pagedBindings = bindings;
    pagedBindings.append(request.limit);
    pagedBindings.append(request.offset);
    auto query = checkedQuery(QStringLiteral("SELECT %1 FROM %2%3 ORDER BY %4 LIMIT ? OFFSET ?")
                                  .arg(quotedSelection.join(QLatin1Char(',')),
                                       quoted(entity.config.table), where,
                                       order.join(QLatin1Char(','))), pagedBindings);
    while (query.next()) result.rows.append(recordMap(query));
    return result;
}

std::optional<QVariantMap> GenericRepository::get(const QString &name, const QString &id,
                                                   const QVariantMap &scope)
{
    const Entity &entity = registered(name);
    require(!id.isEmpty(), "Record id is required");
    QVariantList bindings{id};
    const QString scoped = scopeClause(entity, scope, bindings);
    QStringList selection;
    for (const QString &field : readableColumns(entity)) selection.append(quoted(field));
    auto query = checkedQuery(QStringLiteral("SELECT %1 FROM %2 WHERE \"id\"=?%3 LIMIT 1")
                                  .arg(selection.join(QLatin1Char(',')), quoted(entity.config.table),
                                       scoped.isEmpty() ? QString()
                                                        : QStringLiteral(" AND ") + scoped), bindings);
    if (!query.next()) return std::nullopt;
    return recordMap(query);
}

QVariantMap GenericRepository::create(const QString &name, const QVariantMap &fields,
                                      const QVariantMap &scope)
{
    const Entity &entity = registered(name);
    require(entity.config.allowCreate, "Creation is not allowed");
    QVariantList scopeBindings;
    scopeClause(entity, scope, scopeBindings);
    require(!fields.isEmpty(), "Creation fields are required");
    QStringList columns{QStringLiteral("id")};
    QVariantList values{QUuid::createUuid().toString(QUuid::WithoutBraces)};
    for (auto it = fields.cbegin(); it != fields.cend(); ++it) {
        require(entity.config.fields.value(it.key()).creatable, "Field is not creatable");
        require(!it.value().isNull() || entity.columns[it.key()].nullable,
                "Required field cannot be null");
        columns.append(it.key());
        values.append(it.value());
    }
    for (const QString &field : entity.columnOrder) {
        const Column &column = entity.columns[field];
        const bool managed = field == QLatin1String("id")
            || field == entity.config.scopeField
            || field == QLatin1String("created_at_ms")
            || field == QLatin1String("updated_at_ms");
        require(column.nullable || column.hasDefault || managed || fields.contains(field),
                "Required creation field is missing");
    }
    if (!entity.config.scopeField.isEmpty()) {
        columns.append(entity.config.scopeField);
        values.append(scope.value(entity.config.scopeField));
    }
    const qint64 now = QDateTime::currentMSecsSinceEpoch();
    for (const QString &field : {QStringLiteral("created_at_ms"),
                                 QStringLiteral("updated_at_ms")}) {
        if (!entity.columns.contains(field)) continue;
        columns.append(field);
        values.append(now);
    }
    QStringList quotedColumns;
    for (const QString &field : columns) quotedColumns.append(quoted(field));
    checkedQuery(QStringLiteral("INSERT INTO %1 (%2) VALUES (%3)")
                     .arg(quoted(entity.config.table), quotedColumns.join(QLatin1Char(',')),
                          placeholders(columns.size())), values);
    const auto created = get(name, values.first().toString(), scope);
    if (!created) throw std::runtime_error("Inserted record was not found");
    return *created;
}

std::optional<QVariantMap> GenericRepository::update(const QString &name, const QString &id,
                                                      const QVariantMap &fields,
                                                      const QVariantMap &scope)
{
    const Entity &entity = registered(name);
    require(!id.isEmpty() && !fields.isEmpty(), "Record id and fields are required");
    QStringList assignments;
    QVariantList bindings;
    for (auto it = fields.cbegin(); it != fields.cend(); ++it) {
        require(entity.config.fields.value(it.key()).updatable, "Field is not updatable");
        require(!it.value().isNull() || entity.columns[it.key()].nullable,
                "Required field cannot be null");
        assignments.append(quoted(it.key()) + QStringLiteral("=?"));
        bindings.append(it.value());
    }
    if (entity.columns.contains(QStringLiteral("updated_at_ms"))) {
        assignments.append(QStringLiteral("\"updated_at_ms\"=?"));
        bindings.append(QDateTime::currentMSecsSinceEpoch());
    }
    bindings.append(id);
    const QString scoped = scopeClause(entity, scope, bindings);
    const QString activeOnly = entity.columns.contains(QStringLiteral("is_archive"))
        ? QStringLiteral(" AND \"is_archive\"=0") : QString();
    auto query = checkedQuery(QStringLiteral("UPDATE %1 SET %2 WHERE \"id\"=?%3%4")
                                  .arg(quoted(entity.config.table),
                                       assignments.join(QLatin1Char(',')),
                                       scoped.isEmpty() ? QString()
                                                        : QStringLiteral(" AND ") + scoped,
                                       activeOnly), bindings);
    if (query.numRowsAffected() == 0) return std::nullopt;
    return get(name, id, scope);
}

bool GenericRepository::setArchived(const QString &name, const QString &id, bool archived,
                                    const QVariantMap &scope)
{
    const Entity &entity = registered(name);
    require(entity.config.allowArchive && !id.isEmpty(), "Archiving is not allowed");
    QVariantList bindings{archived ? 1 : 0,
                          archived ? QVariant(QDateTime::currentMSecsSinceEpoch()) : QVariant{}};
    QString sql = QStringLiteral("UPDATE %1 SET \"is_archive\"=?,\"archived_at_ms\"=?")
                      .arg(quoted(entity.config.table));
    if (entity.columns.contains(QStringLiteral("updated_at_ms"))) {
        sql += QStringLiteral(",\"updated_at_ms\"=?");
        bindings.append(QDateTime::currentMSecsSinceEpoch());
    }
    bindings.append(id);
    const QString scoped = scopeClause(entity, scope, bindings);
    sql += QStringLiteral(" WHERE \"id\"=?");
    if (!scoped.isEmpty()) sql += QStringLiteral(" AND ") + scoped;
    return checkedQuery(sql, bindings).numRowsAffected() > 0;
}

bool GenericRepository::remove(const QString &name, const QString &id,
                               const QVariantMap &scope)
{
    const Entity &entity = registered(name);
    require(entity.config.allowDelete && !id.isEmpty(), "Hard deletion is not allowed");
    QVariantList bindings{id};
    const QString scoped = scopeClause(entity, scope, bindings);
    return checkedQuery(QStringLiteral("DELETE FROM %1 WHERE \"id\"=?%2")
                            .arg(quoted(entity.config.table),
                                 scoped.isEmpty() ? QString()
                                                  : QStringLiteral(" AND ") + scoped), bindings)
               .numRowsAffected() > 0;
}
