#pragma once

#include "../../../generated/idea.hpp"
#include "../../../generated/idea_usage.hpp"

#include <QStringList>
#include <QVector>
#include <optional>

class SqliteConnection;

class IdeaRepository final
{
public:
    IdeaRepository();

    QVector<moyu_generated::Idea> ideas(const QVariantMap& filter = {}, const QStringList& order={});
    std::optional<moyu_generated::Idea> idea(const QString &idea_id);
    std::optional<moyu_generated::Idea> createIdea(moyu_generated::Idea value);
    bool updateIdea(const moyu_generated::Idea &value);
    bool setIdeaArchived(const QString &idea_id, bool archived);
    bool deleteIdea(const QString &idea_id);

    QVector<moyu_generated::IdeaUsage> usages(const QString &idea_id, bool include_archived = false);
    bool deleteUsage(const QString &usage_id);

    // 记录灵感在项目对象中的一次采用，并由仓储生成 ID 与采用时间。
    std::optional<moyu_generated::IdeaUsage> recordUsage(moyu_generated::IdeaUsage value);
    // 撤销单条采用记录，不删除灵感本身。
    bool revokeUsage(const QString &usage_id);

private:
    bool replaceTags(const QString &idea_id, const QStringList &tags);
    SqliteConnection &m_connection;
};
