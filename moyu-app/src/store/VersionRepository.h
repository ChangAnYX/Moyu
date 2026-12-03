#pragma once

#include <QVariantMap>
#include <QVector>

class SqliteConnection;
class Store;

class VersionRepository final
{
public:
    QVector<QVariantMap> versions(const QString &chapter_id);
    QVariantMap version(const QString &version_id);
    QString createVersion(const QString &chapter_id, const QVariantMap &fields);
    bool updateVersion(const QString &version_id, const QVariantMap &changes);
    bool deleteVersion(const QString &version_id);

    // 从当前章节正文创建快照，字数与时间字段由仓储生成。
    QString createSnapshot(const QString &chapter_id, const QString &label,
                           const QString &kind);
    // 返回两个版本的正文、字数差和相同标记；不修改数据库。
    QVariantMap compareVersions(const QString &left_id, const QString &right_id);
    // 先保存恢复前正文，再把指定版本恢复到章节；全程一个事务。
    bool restoreVersion(const QString &version_id);

private:
    friend class Store;
    explicit VersionRepository(SqliteConnection &connection);
    SqliteConnection &m_connection;
};
