#include "GenericController.h"

#include "service/store/GenericRepository.h"

#include <stdexcept>

namespace {
GenericRepository::FilterOp filterOp(const QString &name)
{
    using Op = GenericRepository::FilterOp;
    if (name == QLatin1String("eq")) return Op::Equal;
    if (name == QLatin1String("ne")) return Op::NotEqual;
    if (name == QLatin1String("contains")) return Op::Contains;
    if (name == QLatin1String("gt")) return Op::GreaterThan;
    if (name == QLatin1String("gte")) return Op::GreaterOrEqual;
    if (name == QLatin1String("lt")) return Op::LessThan;
    if (name == QLatin1String("lte")) return Op::LessOrEqual;
    if (name == QLatin1String("isNull")) return Op::IsNull;
    if (name == QLatin1String("in")) return Op::In;
    throw std::invalid_argument("Invalid filter operation");
}

GenericRepository::ListQuery listQuery(const QVariantMap &request)
{
    for (auto it = request.cbegin(); it != request.cend(); ++it) {
        if (it.key() != QLatin1String("scope") && it.key() != QLatin1String("filters")
            && it.key() != QLatin1String("sort") && it.key() != QLatin1String("fields")
            && it.key() != QLatin1String("limit") && it.key() != QLatin1String("offset"))
            throw std::invalid_argument("Unknown list option");
    }
    GenericRepository::ListQuery result;
    result.scope = request.value(QStringLiteral("scope")).toMap();
    result.fields = request.value(QStringLiteral("fields")).toStringList();
    if (request.contains(QStringLiteral("limit")))
        result.limit = request.value(QStringLiteral("limit")).toInt();
    if (request.contains(QStringLiteral("offset")))
        result.offset = request.value(QStringLiteral("offset")).toInt();
    for (const QVariant &entry : request.value(QStringLiteral("filters")).toList()) {
        const QVariantMap filter = entry.toMap();
        if (!filter.contains(QStringLiteral("field"))
            || !filter.contains(QStringLiteral("op")))
            throw std::invalid_argument("Filter field and operation are required");
        result.filters.append({filter.value(QStringLiteral("field")).toString(),
                               filterOp(filter.value(QStringLiteral("op")).toString()),
                               filter.value(QStringLiteral("value"))});
    }
    for (const QVariant &entry : request.value(QStringLiteral("sort")).toList()) {
        const QVariantMap sort = entry.toMap();
        const QString order = sort.value(QStringLiteral("order"), QStringLiteral("asc")).toString();
        if (!sort.contains(QStringLiteral("field"))
            || (order != QLatin1String("asc") && order != QLatin1String("desc")))
            throw std::invalid_argument("Invalid sort option");
        result.sort.append({sort.value(QStringLiteral("field")).toString(),
                            order == QLatin1String("desc") ? Qt::DescendingOrder
                                                             : Qt::AscendingOrder});
    }
    return result;
}

QVariantMap badRequest(const std::invalid_argument &error)
{
    return {{QStringLiteral("code"), static_cast<int>(ResponseCode::BadRequest)},
            {QStringLiteral("data"), QVariant{}},
            {QStringLiteral("message"), QString::fromUtf8(error.what())}};
}
}

GenericController::GenericController(ApplicationRuntime &runtime,
                                     GenericRepository &repository, QObject *parent)
    : IController(runtime, parent), m_repository(repository) {}

QVariantMap GenericController::entities()
{
    return reply(ResponseCode::Ok, m_repository.registeredTable());
}

QVariantMap GenericController::describe(const QString &entity)
{
    try { return reply(ResponseCode::Ok, m_repository.describe(entity)); }
    catch (const std::invalid_argument &error) { return badRequest(error); }
    catch (const std::exception &error) { return failure(error); }
}

QVariantMap GenericController::list(const QString &entity, const QVariantMap &request)
{
    try {
        const auto result = m_repository.list(entity, listQuery(request));
        QVariantList rows;
        rows.reserve(result.rows.size());
        for (const QVariantMap &row : result.rows) rows.append(row);
        return reply(ResponseCode::Ok, QVariantMap{{QStringLiteral("rows"), rows},
                                                    {QStringLiteral("total"), result.total}});
    } catch (const std::invalid_argument &error) { return badRequest(error); }
    catch (const std::exception &error) { return failure(error); }
}

QVariantMap GenericController::get(const QString &entity, const QString &id,
                                   const QVariantMap &scope)
{
    try {
        const auto row = m_repository.get(entity, id, scope);
        return row ? reply(ResponseCode::Ok, *row)
                   : reply(ResponseCode::NotFound, {}, QStringLiteral("Record not found"));
    } catch (const std::invalid_argument &error) { return badRequest(error); }
    catch (const std::exception &error) { return failure(error); }
}

QVariantMap GenericController::create(const QString &entity, const QVariantMap &fields,
                                      const QVariantMap &scope)
{
    try {
        const QVariantMap row = m_repository.create(entity, fields, scope);
        emit entityChanged(entity);
        emit changed();
        return reply(ResponseCode::Ok, row);
    } catch (const std::invalid_argument &error) { return badRequest(error); }
    catch (const std::exception &error) { return failure(error); }
}

QVariantMap GenericController::update(const QString &entity, const QString &id,
                                      const QVariantMap &fields, const QVariantMap &scope)
{
    try {
        const auto row = m_repository.update(entity, id, fields, scope);
        if (!row) return reply(ResponseCode::NotFound, {}, QStringLiteral("Record not found"));
        emit entityChanged(entity);
        emit changed();
        return reply(ResponseCode::Ok, *row);
    } catch (const std::invalid_argument &error) { return badRequest(error); }
    catch (const std::exception &error) { return failure(error); }
}

QVariantMap GenericController::setArchived(const QString &entity, const QString &id,
                                           bool archived, const QVariantMap &scope)
{
    try {
        if (!m_repository.setArchived(entity, id, archived, scope))
            return reply(ResponseCode::NotFound, {}, QStringLiteral("Record not found"));
        const auto row = m_repository.get(entity, id, scope);
        if (!row) return reply(ResponseCode::StorageError, {}, QStringLiteral("Updated record not found"));
        emit entityChanged(entity);
        emit changed();
        return reply(ResponseCode::Ok, *row);
    } catch (const std::invalid_argument &error) { return badRequest(error); }
    catch (const std::exception &error) { return failure(error); }
}

QVariantMap GenericController::remove(const QString &entity, const QString &id,
                                      const QVariantMap &scope)
{
    try {
        if (!m_repository.remove(entity, id, scope))
            return reply(ResponseCode::NotFound, {}, QStringLiteral("Record not found"));
        emit entityChanged(entity);
        emit changed();
        return reply(ResponseCode::Ok, QVariantMap{{QStringLiteral("id"), id}});
    } catch (const std::invalid_argument &error) { return badRequest(error); }
    catch (const std::exception &error) { return failure(error); }
}
