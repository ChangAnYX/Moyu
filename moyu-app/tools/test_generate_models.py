"""Focused checks for the migration-backed header generator."""

from pathlib import Path
import tempfile
import unittest

import generate_models


class GenerateModelsTests(unittest.TestCase):
    def setUp(self) -> None:
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        self.root = Path(self.temp.name)
        self.migrations = self.root / "migrations"
        self.output = self.root / "generated"
        self.migrations.mkdir()

    def write_migration(self, name: str, sql: str) -> None:
        (self.migrations / name).write_text(sql, encoding="utf-8")

    def generate(self) -> dict[str, str]:
        schema, annotations = generate_models.load_schema(self.migrations)
        return generate_models.render_all(schema, annotations)

    def test_replays_migrations_and_generates_optional_and_bool(self) -> None:
        self.write_migration("001-schema.sql", """
-- @comment users People
CREATE TABLE users (
    -- @comment users.id Identifier
    id INTEGER NOT NULL PRIMARY KEY,
    -- @comment users.name Display name
    name TEXT NOT NULL
);
""")
        self.write_migration("002-email.sql", """
-- @comment users.email Optional email
ALTER TABLE users ADD COLUMN email TEXT;
""")
        self.write_migration("003-active.sql", """
-- @comment users.active Enabled
-- @cpp_type users.active bool
ALTER TABLE users ADD COLUMN active INTEGER NOT NULL DEFAULT 0;
""")
        files = self.generate()
        self.assertIn("user.hpp", files)
        self.assertIn("std::optional<QString> email; // Optional email", files["user.hpp"])
        self.assertIn("bool active{}; // Enabled", files["user.hpp"])
        self.assertIn("namespace moyu_generated {", files["user.hpp"])
        self.assertIn("namespace mapping {", files["user.hpp"])
        self.assertIn("inline User userFromRecord(const QSqlRecord& record)", files["user.hpp"])
        self.assertIn("static User fromVarMap(const QVariantMap& map)", files["user.hpp"])
        self.assertIn("QVariantMap toVarMap() const", files["user.hpp"])
        self.assertIn("mapping::mapNullable<QString>(map, QStringLiteral(\"email\")", files["user.hpp"])
        self.assertIn("email ? mapping::mapOutput(*email) : QVariant{}", files["user.hpp"])
        self.assertNotIn("static User fromRecord", files["user.hpp"])
        self.assertNotIn("moyu_generated_detail", files["user.hpp"])
        self.assertIn("inline QList<T> mapAll(QSqlQuery& query", files["record_mapping.hpp"])
        self.assertIn("namespace mapping {", files["record_mapping.hpp"])
        self.assertNotIn("struct Converter", files["record_mapping.hpp"])
        self.assertNotIn("QJson", files["user.hpp"])
        self.assertTrue(generate_models.sync_output(self.output, files, check=False))
        self.assertFalse(generate_models.sync_output(self.output, files, check=True))

    def test_missing_comment_fails_closed(self) -> None:
        self.write_migration("001-schema.sql", """
-- @comment users People
CREATE TABLE users (id INTEGER NOT NULL);
""")
        with self.assertRaisesRegex(generate_models.GenerationError, "users.id"):
            self.generate()

    def test_bad_reference_fails_closed(self) -> None:
        self.write_migration("001-schema.sql", """
-- @comment users People
-- @comment users.typo Not a column
CREATE TABLE users (id INTEGER NOT NULL);
""")
        with self.assertRaisesRegex(generate_models.GenerationError, "missing users.typo"):
            generate_models.load_schema(self.migrations)


if __name__ == "__main__":
    unittest.main()
