#pragma once
// AUTO-GENERATED. DO NOT EDIT.

#include <QByteArray>
#include <QList>
#include <QMetaType>
#include <QSqlError>
#include <QSqlQuery>
#include <QSqlRecord>
#include <QString>
#include <QVariant>
#include <QVariantMap>
#include <cmath>
#include <optional>
#include <stdexcept>
#include <string>
#include <type_traits>

namespace moyu_generated {
namespace mapping {
inline QVariant fieldValue(const QSqlRecord& record, const QString& name, const char* key)
{
    const int index = record.indexOf(name);
    if (index < 0) throw std::invalid_argument(std::string("Missing column: ") + key);
    return record.value(index);
}

inline void wrongType(const char* key)
{
    throw std::invalid_argument(std::string("Invalid column type: ") + key);
}

template <typename T>
inline T convert(const QVariant& value, const char* key)
{
    const int type = value.metaType().id();
    if constexpr (std::is_same_v<T, QString>) {
        if (type != QMetaType::QString) wrongType(key);
        return value.toString();
    } else if constexpr (std::is_same_v<T, qint64>) {
        if (type != QMetaType::Int && type != QMetaType::UInt
            && type != QMetaType::LongLong && type != QMetaType::ULongLong) wrongType(key);
        bool ok = false;
        const qint64 result = value.toLongLong(&ok);
        if (!ok) wrongType(key);
        return result;
    } else if constexpr (std::is_same_v<T, double>) {
        if (type != QMetaType::Double && type != QMetaType::Float
            && type != QMetaType::Int && type != QMetaType::LongLong) wrongType(key);
        bool ok = false;
        const double result = value.toDouble(&ok);
        if (!ok) wrongType(key);
        return result;
    } else if constexpr (std::is_same_v<T, QByteArray>) {
        if (type != QMetaType::QByteArray) wrongType(key);
        return value.toByteArray();
    } else if constexpr (std::is_same_v<T, bool>) {
        if (type == QMetaType::Bool) return value.toBool();
        const qint64 number = convert<qint64>(value, key);
        if (number != 0 && number != 1) wrongType(key);
        return number == 1;
    } else {
        static_assert(std::is_same_v<T, void>, "Unsupported record type");
    }
}

template <typename T>
inline T required(const QSqlRecord& record, const QString& name, const char* key)
{
    const QVariant value = fieldValue(record, name, key);
    if (value.isNull()) throw std::invalid_argument(std::string("Null column: ") + key);
    return convert<T>(value, key);
}

template <typename T>
inline std::optional<T> nullable(const QSqlRecord& record, const QString& name, const char* key)
{
    const QVariant value = fieldValue(record, name, key);
    if (value.isNull()) return std::nullopt;
    return convert<T>(value, key);
}

inline QVariant mapField(const QVariantMap& map, const QString& name, const char* key)
{
    if (!map.contains(name))
        throw std::invalid_argument(std::string("Missing key: ") + key);
    return map.value(name);
}

template <typename T>
inline T convertMapValue(const QVariant& value, const char* key)
{
    const int type = value.metaType().id();
    if constexpr (std::is_same_v<T, qint64>) {
        if (type == QMetaType::QString) {
            bool ok = false;
            const QString text = value.toString();
            const qint64 number = text.toLongLong(&ok, 10);
            if (!ok || QString::number(number) != text) wrongType(key);
            return number;
        }
        if (type == QMetaType::Double || type == QMetaType::Float) {
            const double number = value.toDouble();
            constexpr double limit = 9007199254740991.0;
            if (!std::isfinite(number) || std::abs(number) > limit
                || std::trunc(number) != number) wrongType(key);
            return static_cast<qint64>(number);
        }
        return convert<qint64>(value, key);
    } else if constexpr (std::is_same_v<T, bool>) {
        if (type != QMetaType::Bool) wrongType(key);
        return value.toBool();
    } else if constexpr (std::is_same_v<T, QByteArray>) {
        if (type != QMetaType::QString) wrongType(key);
        const QByteArray encoded = value.toString().toLatin1();
        const auto decoded = QByteArray::fromBase64Encoding(
            encoded, QByteArray::AbortOnBase64DecodingErrors);
        if (!decoded || decoded.decoded.toBase64() != encoded) wrongType(key);
        return decoded.decoded;
    } else {
        return convert<T>(value, key);
    }
}

template <typename T>
inline T mapRequired(const QVariantMap& map, const QString& name, const char* key)
{
    const QVariant value = mapField(map, name, key);
    if (value.isNull()) throw std::invalid_argument(std::string("Null key: ") + key);
    return convertMapValue<T>(value, key);
}

template <typename T>
inline std::optional<T> mapNullable(const QVariantMap& map, const QString& name, const char* key)
{
    const QVariant value = mapField(map, name, key);
    if (value.isNull()) return std::nullopt;
    return convertMapValue<T>(value, key);
}

template <typename T>
inline QVariant mapOutput(const T& value)
{
    if constexpr (std::is_same_v<T, qint64>) {
        constexpr qint64 limit = 9007199254740991LL;
        if (value < -limit || value > limit) return QString::number(value);
    } else if constexpr (std::is_same_v<T, QByteArray>) {
        return QString::fromLatin1(value.toBase64());
    }
    return QVariant::fromValue(value);
}

// Expects an active query positioned before its first row.
template <typename T>
inline QList<T> mapAll(QSqlQuery& query, T (*map)(const QSqlRecord&))
{
    if (!query.isActive()) throw std::invalid_argument("Inactive QSqlQuery");
    QList<T> result;
    while (query.next()) result.append(map(query.record()));
    if (query.lastError().isValid())
        throw std::runtime_error(query.lastError().text().toStdString());
    return result;
}
} // namespace mapping
} // namespace moyu_generated
