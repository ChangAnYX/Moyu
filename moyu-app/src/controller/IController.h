#pragma once

#include "runtimer/ApplicationRuntime.h"
#include "domain/Response.h"

#include <QObject>
#include <QVariantList>
#include <QVariantMap>
#include <QVector>
#include <initializer_list>
#include <optional>
#include <stdexcept>
#include <utility>

class IController : public QObject
{
    Q_OBJECT
public:
    explicit IController(ApplicationRuntime &runtime, QObject *parent = nullptr)
        : QObject(parent), m_runtime(runtime) {}

signals:
    void changed();

protected:
    static QVariantMap reply(ResponseCode code, const QVariant &data = {}, const QString &message = {})
    {
        return {{QStringLiteral("code"), static_cast<int>(code)},
                {QStringLiteral("data"), data},
                {QStringLiteral("message"), message}};
    }

    QVariantMap failure(const std::exception &error)
    {
        const QString message = QString::fromUtf8(error.what());
        m_runtime.log().error(message);
        return reply(ResponseCode::StorageError, {}, message);
    }

    template <typename T>
    static T createInput(const QVariantMap &fields, std::initializer_list<const char *> requiredStrings)
    {
        QVariantMap record = T{}.toVarMap();
        for (const char *name : requiredStrings)
            record.insert(QString::fromLatin1(name), QStringLiteral(""));
        for (auto it = fields.cbegin(); it != fields.cend(); ++it) {
            if (!record.contains(it.key()) || it.key() == QLatin1String("id")
                || it.key() == QLatin1String("is_archive")
                || it.key() == QLatin1String("archived_at_ms")
                || it.key() == QLatin1String("created_at_ms")
                || it.key() == QLatin1String("updated_at_ms")
                || it.key() == QLatin1String("used_at_ms"))
                throw std::invalid_argument("Invalid creation field");
            record.insert(it.key(), it.value());
        }
        return T::fromVarMap(record);
    }

    template <typename T>
    static QVariantList rows(const QVector<T> &values)
    {
        QVariantList result;
        result.reserve(values.size());
        for (const T &value : values) result.append(value.toVarMap());
        return result;
    }

    template <typename R, typename T, typename... Args, typename... CallArgs>
    QVariantMap readList(R &repository, QVector<T> (R::*method)(Args...), CallArgs &&...args)
    {
        try {
            return reply(ResponseCode::Ok, rows((repository.*method)(std::forward<CallArgs>(args)...)));
        } catch (const std::exception &error) { return failure(error); }
    }

    template <typename R, typename T>
    QVariantMap readOne(R &repository, std::optional<T> (R::*method)(const QString &), const QString &id)
    {
        try {
            const auto value = (repository.*method)(id);
            return value ? reply(ResponseCode::Ok, value->toVarMap())
                         : reply(ResponseCode::NotFound, {}, QStringLiteral("Record not found"));
        } catch (const std::exception &error) { return failure(error); }
    }

    template <typename R, typename T>
    QVariantMap createOne(R &repository, std::optional<T> (R::*method)(T),
                          const QVariantMap &fields, std::initializer_list<const char *> strings)
    {
        try {
            const auto value = (repository.*method)(createInput<T>(fields, strings));
            if (!value) return reply(ResponseCode::BadRequest, {}, QStringLiteral("Invalid record"));
            emit changed();
            return reply(ResponseCode::Ok, value->toVarMap());
        } catch (const std::invalid_argument &error) {
            return reply(ResponseCode::BadRequest, {}, QString::fromUtf8(error.what()));
        } catch (const std::exception &error) { return failure(error); }
    }

    template <typename R, typename T>
    QVariantMap updateOne(R &repository, std::optional<T> (R::*getter)(const QString &),
                          bool (R::*method)(const T &), const QVariantMap &record)
    {
        try {
            const T value = T::fromVarMap(record);
            if (value.id.isEmpty())
                return reply(ResponseCode::BadRequest, {}, QStringLiteral("Record id is required"));
            if (!(repository.*getter)(value.id))
                return reply(ResponseCode::NotFound, {}, QStringLiteral("Record not found"));
            if (!(repository.*method)(value))
                return reply(ResponseCode::BadRequest, {}, QStringLiteral("Invalid record"));
            const auto updated = (repository.*getter)(value.id);
            if (updated) emit changed();
            return updated ? reply(ResponseCode::Ok, updated->toVarMap())
                           : reply(ResponseCode::StorageError, {}, QStringLiteral("Updated record not found"));
        } catch (const std::invalid_argument &error) {
            return reply(ResponseCode::BadRequest, {}, QString::fromUtf8(error.what()));
        } catch (const std::exception &error) { return failure(error); }
    }

    template <typename R, typename T, typename... Args, typename... CallArgs>
    QVariantMap execute(R &repository, bool (R::*method)(Args...),
                        std::optional<T> (R::*getter)(const QString &),
                        const QString &id, CallArgs &&...args)
    {
        try {
            if (!(repository.*getter)(id))
                return reply(ResponseCode::NotFound, {}, QStringLiteral("Record not found"));
            if (!(repository.*method)(std::forward<CallArgs>(args)...))
                return reply(ResponseCode::BadRequest, {}, QStringLiteral("Operation failed"));
            const auto value = (repository.*getter)(id);
            emit changed();
            return reply(ResponseCode::Ok, value ? QVariant(value->toVarMap())
                                                 : QVariant(QVariantMap{{QStringLiteral("id"), id}}));
        } catch (const std::exception &error) { return failure(error); }
    }

    ApplicationRuntime &m_runtime;
};
