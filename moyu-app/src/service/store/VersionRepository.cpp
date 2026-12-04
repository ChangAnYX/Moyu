#include "VersionRepository.h"
#include "conn/SqliteConnection.h"

#include <QDateTime>
#include <QUuid>

using moyu_generated::ChapterVersion;

namespace {
int countCharacters(const QString &body)
{
    int count = 0;
    for (const QChar character : body)
        if (!character.isSpace()) ++count;
    return count;
}
}

VersionRepository::VersionRepository() : m_connection(SqliteConnection::instance()) {}

QVector<ChapterVersion> VersionRepository::versions(const QString &chapter_id)
{
    auto query = m_connection.query(QStringLiteral("SELECT * FROM chapter_versions WHERE chapter_id=? "
                                                  "ORDER BY created_at_ms DESC, id DESC"), {chapter_id});
    return moyu_generated::mapping::mapAll(query, moyu_generated::mapping::chapterVersionFromRecord);
}

std::optional<ChapterVersion> VersionRepository::version(const QString &version_id)
{
    auto query = m_connection.query(QStringLiteral("SELECT * FROM chapter_versions WHERE id=? LIMIT 1"),
                                    {version_id});
    const auto rows = moyu_generated::mapping::mapAll(query, moyu_generated::mapping::chapterVersionFromRecord);
    if (rows.isEmpty()) return std::nullopt;
    return rows.first();
}

std::optional<ChapterVersion> VersionRepository::createVersion(ChapterVersion value)
{
    if (value.chapter_id.isEmpty() || value.kind.isEmpty() || value.word_count < 0)
        return std::nullopt;
    auto parent = m_connection.query(QStringLiteral("SELECT project_id FROM chapters WHERE id=? LIMIT 1"),
                                     {value.chapter_id});
    if (!parent.next()) return std::nullopt;
    value.project_id = parent.value(0).toString();
    value.id = QUuid::createUuid().toString(QUuid::WithoutBraces);
    value.created_at_ms = QDateTime::currentMSecsSinceEpoch();
    value.updated_at_ms = value.created_at_ms;
    if (!m_connection.execute(QStringLiteral(
            "INSERT INTO chapter_versions (id,project_id,chapter_id,label,kind,body,"
            "word_count,created_at_ms,updated_at_ms) VALUES (?,?,?,?,?,?,?,?,?)"),
            {value.id, value.project_id, value.chapter_id, value.label, value.kind,
             value.body, value.word_count, value.created_at_ms, value.updated_at_ms}))
        return std::nullopt;
    return version(value.id);
}

bool VersionRepository::updateVersion(const ChapterVersion &value)
{
    if (value.id.isEmpty() || !version(value.id)) return false;
    return m_connection.execute(QStringLiteral(
        "UPDATE chapter_versions SET label=?,updated_at_ms=? WHERE id=?"),
        {value.label, QDateTime::currentMSecsSinceEpoch(), value.id});
}

bool VersionRepository::deleteVersion(const QString &version_id)
{
    if (!version(version_id)) return false;
    return m_connection.execute(QStringLiteral("DELETE FROM chapter_versions WHERE id=?"), {version_id});
}

std::optional<ChapterVersion> VersionRepository::createSnapshot(
    const QString &chapter_id, const QString &label, const QString &kind)
{
    auto parent = m_connection.query(QStringLiteral("SELECT body FROM chapters WHERE id=? LIMIT 1"),
                                     {chapter_id});
    if (!parent.next() || kind.isEmpty()) return std::nullopt;
    ChapterVersion value;
    value.chapter_id = chapter_id;
    value.label = label;
    value.kind = kind;
    value.body = parent.value(0).toString();
    value.word_count = countCharacters(value.body);
    return createVersion(value);
}

std::optional<VersionComparison> VersionRepository::compareVersions(
    const QString &left_id, const QString &right_id)
{
    const auto left = version(left_id);
    const auto right = version(right_id);
    if (!left || !right || left->chapter_id != right->chapter_id) return std::nullopt;
    return VersionComparison{left_id, right_id, left->body, right->body,
                             left->body == right->body, right->word_count - left->word_count};
}

bool VersionRepository::restoreVersion(const QString &version_id)
{
    const auto source = version(version_id);
    if (!source || !m_connection.begin()) return false;
    const QString chapterId = source->chapter_id;
    if (!createSnapshot(chapterId, QStringLiteral("恢复前版本"), QStringLiteral("human"))
        || !m_connection.execute(QStringLiteral("UPDATE chapters SET body=?,updated_at_ms=? WHERE id=?"),
                                 {source->body, QDateTime::currentMSecsSinceEpoch(), chapterId})
        || !createSnapshot(chapterId, QStringLiteral("恢复：") + source->label,
                           QStringLiteral("human"))) {
        m_connection.rollback();
        return false;
    }
    if (!m_connection.commit()) { m_connection.rollback(); return false; }
    return true;
}
