"""Generate header-only Qt row models from numbered SQLite migrations.

Usage:
    python tools/generate_models.py
    python tools/generate_models.py --check

Only the migration SQL is authoritative. Column types and nullability come from
SQLite; -- @comment annotations provide human-readable descriptions. An
optional -- @cpp_type table.column bool annotation distinguishes a Boolean
INTEGER from other integers without parsing CREATE TABLE statements.
"""

from __future__ import annotations

import argparse
import difflib
import os
from pathlib import Path
import re
import sqlite3
import sys
import tempfile


APP_ROOT = Path(__file__).resolve().parents[1]
MIGRATION_NAME = re.compile(r"^(\d+)[_-].+\.sql$")
ANNOTATION = re.compile(
    r"--\s*@(?P<kind>comment|cpp_type)\s+"
    r"(?P<target>[a-z_][a-z_0-9]*(?:\.[a-z_][a-z_0-9]*)?)\s+"
    r"(?P<value>.+?)\s*$"
)
SQL_TYPES = {
    "TEXT": "QString",
    "INTEGER": "qint64",
    "REAL": "double",
    "BLOB": "QByteArray",
}
MARKER = "// AUTO-GENERATED. DO NOT EDIT."


class GenerationError(Exception):
    pass


def migration_files(directory: Path) -> list[Path]:
    numbered: list[tuple[int, Path]] = []
    for path in directory.glob("*.sql"):
        match = MIGRATION_NAME.fullmatch(path.name)
        if match:
            numbered.append((int(match.group(1)), path))
    numbered.sort(key=lambda item: (item[0], item[1].name))
    if not numbered:
        raise GenerationError(f"No numbered migrations found in {directory}")
    versions = [version for version, _ in numbered]
    if len(set(versions)) != len(versions):
        raise GenerationError("Duplicate migration version")
    return [path for _, path in numbered]


def reflected_schema(db: sqlite3.Connection) -> dict[str, list[sqlite3.Row]]:
    tables = db.execute(
        "SELECT name FROM sqlite_schema WHERE type = 'table' "
        "AND name NOT LIKE 'sqlite_%' ORDER BY name"
    ).fetchall()
    schema: dict[str, list[sqlite3.Row]] = {}
    for (table,) in tables:
        quoted = '"' + table.replace('"', '""') + '"'
        schema[table] = db.execute(f"PRAGMA table_xinfo({quoted})").fetchall()
    return schema


def parse_annotations(sql: str, path: Path) -> dict[tuple[str, str], str]:
    found: dict[tuple[str, str], str] = {}
    for number, line in enumerate(sql.splitlines(), 1):
        if "-- @" not in line:
            continue
        match = ANNOTATION.search(line)
        if not match:
            raise GenerationError(f"{path}:{number}: malformed annotation")
        kind, target, value = match.group("kind", "target", "value")
        key = (kind, target)
        if key in found:
            raise GenerationError(f"{path}:{number}: duplicate @{kind} for {target}")
        found[key] = value.strip()
    return found


def load_schema(directory: Path) -> tuple[dict[str, list[sqlite3.Row]], dict[tuple[str, str], str]]:
    db = sqlite3.connect(":memory:")
    annotations: dict[tuple[str, str], str] = {}
    try:
        for path in migration_files(directory):
            sql = path.read_text(encoding="utf-8")
            local = parse_annotations(sql, path)
            try:
                db.executescript(sql)
            except sqlite3.Error as error:
                raise GenerationError(f"{path}: {error}") from error
            schema = reflected_schema(db)
            for (kind, target), value in local.items():
                table, dot, column = target.partition(".")
                if table not in schema or (dot and column not in {row[1] for row in schema[table]}):
                    raise GenerationError(f"{path}: @{kind} references missing {target}")
                if kind == "cpp_type":
                    if not dot or value != "bool":
                        raise GenerationError(f"{path}: unsupported @cpp_type {target} {value}")
                    declared = next(row[2] for row in schema[table] if row[1] == column)
                    if declared.upper() != "INTEGER":
                        raise GenerationError(f"{path}: bool override requires INTEGER: {target}")
                annotations[(kind, target)] = value
        return reflected_schema(db), annotations
    finally:
        db.close()


def type_name(table: str) -> str:
    parts = table.split("_")
    last = parts[-1]
    if last.endswith("ies"):
        parts[-1] = last[:-3] + "y"
    elif last.endswith("s") and not last.endswith("ss"):
        parts[-1] = last[:-1]
    return "".join(part.capitalize() for part in parts)


def cpp_field_type(table: str, row: sqlite3.Row, annotations: dict[tuple[str, str], str]) -> str:
    name, declared = row[1], row[2].upper()
    if declared not in SQL_TYPES:
        raise GenerationError(f"Unsupported SQL type {table}.{name}: {declared!r}")
    result = annotations.get(("cpp_type", f"{table}.{name}"), SQL_TYPES[declared])
    return f"std::optional<{result}>" if not row[3] else result


RECORD_HELPERS = """#pragma once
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
"""


def render_model(table: str, columns: list[sqlite3.Row], annotations: dict[tuple[str, str], str]) -> tuple[str, str]:
    comment = annotations.get(("comment", table))
    if not comment:
        raise GenerationError(f"Missing @comment for table {table}")
    name = type_name(table)
    converter = name[0].lower() + name[1:] + "FromRecord"
    filename = "_".join(word.lower() for word in re.findall(r"[A-Z][a-z0-9]*", name)) + ".hpp"
    lines = [
        "#pragma once", MARKER, "", '#include "record_mapping.hpp"', "",
        "namespace moyu_generated {", "", f"// {comment}",
        f"struct {name} {{",
    ]
    for row in columns:
        column = row[1]
        description = annotations.get(("comment", f"{table}.{column}"))
        if not description:
            raise GenerationError(f"Missing @comment for {table}.{column}")
        field_type = cpp_field_type(table, row, annotations)
        default = "{}" if field_type in ("qint64", "double", "bool") else ""
        lines.append(f"    {field_type} {column}{default}; // {description}")
    lines.extend(["", f"    static {name} fromVarMap(const QVariantMap& map)", "    {", f"        {name} result;"])
    for row in columns:
        column = row[1]
        field_type = cpp_field_type(table, row, annotations)
        nullable = field_type.startswith("std::optional<")
        scalar = field_type[len("std::optional<"):-1] if nullable else field_type
        method = "mapNullable" if nullable else "mapRequired"
        lines.append(
            f'        result.{column} = mapping::{method}<{scalar}>('
            f'map, QStringLiteral("{column}"), "{table}.{column}");'
        )
    lines.extend(["        return result;", "    }", "", "    QVariantMap toVarMap() const", "    {", "        QVariantMap map;"])
    for row in columns:
        column = row[1]
        field_type = cpp_field_type(table, row, annotations)
        if field_type.startswith("std::optional<"):
            output = f"{column} ? mapping::mapOutput(*{column}) : QVariant{{}}"
        else:
            output = f"mapping::mapOutput({column})"
        lines.append(f'        map.insert(QStringLiteral("{column}"), {output});')
    lines.extend(["        return map;", "    }", "};", "", "namespace mapping {",
                  f"inline {name} {converter}(const QSqlRecord& record)", "{", f"    {name} result;"])
    for row in columns:
        column = row[1]
        field_type = cpp_field_type(table, row, annotations)
        nullable = field_type.startswith("std::optional<")
        scalar = field_type[len("std::optional<"):-1] if nullable else field_type
        method = "nullable" if nullable else "required"
        lines.append(
            f'    result.{column} = {method}<{scalar}>('
            f'record, QStringLiteral("{column}"), "{table}.{column}");'
        )
    lines.extend(["    return result;", "}", "} // namespace mapping", "} // namespace moyu_generated", ""])
    return filename, "\n".join(lines)


def render_all(schema: dict[str, list[sqlite3.Row]], annotations: dict[tuple[str, str], str]) -> dict[str, str]:
    files = {"record_mapping.hpp": RECORD_HELPERS}
    for table, columns in schema.items():
        filename, content = render_model(table, columns, annotations)
        if filename in files:
            raise GenerationError(f"Duplicate generated filename: {filename}")
        files[filename] = content
    return files


def sync_output(output: Path, files: dict[str, str], check: bool) -> bool:
    existing = {path.name: path for path in output.glob("*.hpp")} if output.exists() else {}
    stale = sorted(name for name in existing if name not in files)
    for name in stale:
        if MARKER not in existing[name].read_text(encoding="utf-8").splitlines()[:3]:
            raise GenerationError(f"Refusing to remove non-generated header: {existing[name]}")
    changed = False
    for name, content in sorted(files.items()):
        path = output / name
        previous = path.read_text(encoding="utf-8") if path.exists() else ""
        if previous == content:
            continue
        changed = True
        if check:
            diff = difflib.unified_diff(previous.splitlines(), content.splitlines(),
                                        fromfile=str(path), tofile="regenerated", lineterm="")
            print("\n".join(diff), file=sys.stderr)
            continue
        output.mkdir(parents=True, exist_ok=True)
        with tempfile.NamedTemporaryFile("w", encoding="utf-8", newline="\n", dir=output,
                                         prefix=f".{name}.", delete=False) as temporary:
            temporary.write(content)
            temporary_path = Path(temporary.name)
        try:
            os.replace(temporary_path, path)
        finally:
            temporary_path.unlink(missing_ok=True)
    if stale:
        changed = True
        for name in stale:
            if check:
                print(f"Stale generated header: {existing[name]}", file=sys.stderr)
            else:
                existing[name].unlink()
    return changed


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--migrations", type=Path, default=APP_ROOT / "res/sql")
    parser.add_argument("--output", type=Path, default=APP_ROOT / "generated")
    parser.add_argument("--check", action="store_true", help="Compare without modifying generated headers")
    args = parser.parse_args(argv)
    try:
        schema, annotations = load_schema(args.migrations)
        files = render_all(schema, annotations)
        changed = sync_output(args.output, files, args.check)
    except (GenerationError, OSError) as error:
        print(f"generate_models: {error}", file=sys.stderr)
        return 1
    if args.check and changed:
        return 1
    print(f"{len(schema)} models, {len(files)} headers: {'checked' if args.check else 'generated'}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
