#pragma once

#include <QVariantMap>
#include <QVector>

class SqliteConnection;
class Store;

class IdeaRepository final
{
public:
    QVector<QVariantMap> ideas(const QString &project_id = {}, bool include_archived = false);
    QVariantMap idea(const QString &idea_id);
    QString createIdea(const QVariantMap &fields);
    bool updateIdea(const QString &idea_id, const QVariantMap &changes);
    bool setIdeaArchived(const QString &idea_id, bool archived);
    bool deleteIdea(const QString &idea_id);
    QVector<QVariantMap> tags(const QString &idea_id, bool include_archived = false);
    QVector<QVariantMap> usages(const QString &idea_id, bool include_archived = false);
    bool deleteUsage(const QString &usage_id);

    // 在同一事务中创建灵感及标签，失败时不保留空灵感。
    QString createIdeaWithTags(const QVariantMap &fields, const QStringList &tags);
    // 原子替换标签集合；未变化的标签保留创建时间。
    bool setTags(const QString &idea_id, const QStringList &tags);
    // 记录灵感在项目对象中的一次采用，并由仓储生成 ID 与采用时间。
    QString recordUsage(const QString &idea_id, const QString &project_id,
                        const QString &target_kind, const QString &target_id);
    // 撤销单条采用记录，不删除灵感本身。
    bool revokeUsage(const QString &usage_id);

private:
    friend class Store;
    explicit IdeaRepository(SqliteConnection &connection);
    SqliteConnection &m_connection;
};
