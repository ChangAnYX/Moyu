#include "generated/chapter_cast.hpp"

#include <QJsonObject>
#include <QMetaType>
#include <QVariantMap>

#include <cassert>
#include <limits>
#include <stdexcept>

using namespace moyu_generated;

int main()
{
    ChapterCast cast;
    cast.project_id = QStringLiteral("project-1");
    cast.chapter_id = QStringLiteral("chapter-1");
    cast.persona_id = QStringLiteral("persona-1");
    cast.sort_order = 3;
    cast.created_at_ms = std::numeric_limits<qint64>::max();
    cast.updated_at_ms = 123456789;
    cast.is_archive = false;

    const QVariantMap map = cast.toVarMap();
    assert(map.contains(QStringLiteral("archived_at_ms")));
    assert(map.value(QStringLiteral("archived_at_ms")).isNull());
    assert(map.value(QStringLiteral("created_at_ms")).metaType().id() == QMetaType::QString);
    const ChapterCast restored = ChapterCast::fromVarMap(
        QJsonObject::fromVariantMap(map).toVariantMap());
    assert(restored.project_id == cast.project_id);
    assert(restored.created_at_ms == cast.created_at_ms);
    assert(restored.sort_order == cast.sort_order);
    assert(!restored.archived_at_ms);

    const auto rejects = [](const QVariantMap& input) {
        try {
            ChapterCast::fromVarMap(input);
        } catch (const std::invalid_argument&) {
            return true;
        }
        return false;
    };
    QVariantMap invalid = map;
    invalid.remove(QStringLiteral("archived_at_ms"));
    assert(rejects(invalid));
    invalid = map;
    invalid.insert(QStringLiteral("project_id"), QVariant{});
    assert(rejects(invalid));
    invalid = map;
    invalid.insert(QStringLiteral("created_at_ms"), 9007199254740992.0);
    assert(rejects(invalid));
    invalid = map;
    invalid.insert(QStringLiteral("created_at_ms"), QStringLiteral("9223372036854775808"));
    assert(rejects(invalid));

    const QByteArray bytes("\x00\x01\xff", 3);
    const QVariant encoded = mapping::mapOutput(bytes);
    assert(mapping::convertMapValue<QByteArray>(encoded, "blob") == bytes);
}
