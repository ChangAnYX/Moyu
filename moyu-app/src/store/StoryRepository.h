#pragma once

#include <QVariantMap>
#include <QVector>

class SqliteConnection;
class Store;

class StoryRepository final
{
public:
    QVector<QVariantMap> personas(const QString &project_id, bool include_archived = false);
    QVariantMap persona(const QString &persona_id);
    QString createPersona(const QString &project_id, const QVariantMap &fields);
    bool updatePersona(const QString &persona_id, const QVariantMap &changes);
    bool setPersonaArchived(const QString &persona_id, bool archived);
    bool deletePersona(const QString &persona_id);

    QVector<QVariantMap> capabilities(const QString &persona_id, bool include_archived = false);
    QVariantMap capability(const QString &capability_id);
    QString createCapability(const QString &persona_id, const QVariantMap &fields);
    bool updateCapability(const QString &capability_id, const QVariantMap &changes);
    bool setCapabilityArchived(const QString &capability_id, bool archived);
    bool deleteCapability(const QString &capability_id);

    QVector<QVariantMap> loreEntries(const QString &project_id, bool include_archived = false);
    QVariantMap loreEntry(const QString &lore_id);
    QString createLoreEntry(const QString &project_id, const QVariantMap &fields);
    bool updateLoreEntry(const QString &lore_id, const QVariantMap &changes);
    bool setLoreEntryArchived(const QString &lore_id, bool archived);
    bool deleteLoreEntry(const QString &lore_id);

    QVector<QVariantMap> importantItems(const QString &project_id, bool include_archived = false);
    QVariantMap importantItem(const QString &item_id);
    QString createImportantItem(const QString &project_id, const QVariantMap &fields);
    bool updateImportantItem(const QString &item_id, const QVariantMap &changes);
    bool setImportantItemArchived(const QString &item_id, bool archived);
    bool deleteImportantItem(const QString &item_id);

    QVector<QVariantMap> relations(const QString &project_id, bool include_archived = false);
    QVariantMap relation(const QString &relation_id);
    QString createRelation(const QString &project_id, const QVariantMap &fields);
    bool updateRelation(const QString &relation_id, const QVariantMap &changes);
    bool setRelationArchived(const QString &relation_id, bool archived);
    bool deleteRelation(const QString &relation_id);

    // 在同一事务中创建人物及初始能力；任一能力无效时回滚整个人物。
    QString createPersonaWithCapabilities(const QString &project_id,
                                          const QVariantMap &persona_fields,
                                          const QVector<QVariantMap> &capability_fields);
    // 按项目与类型查询可作为关系端点的对象，返回原始数据库字段。
    QVector<QVariantMap> relationTargets(const QString &project_id,
                                          const QString &kind);

private:
    friend class Store;
    explicit StoryRepository(SqliteConnection &connection);
    bool deleteRelationsForTarget(const QString &target_id);
    SqliteConnection &m_connection;
};
