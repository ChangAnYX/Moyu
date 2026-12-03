#pragma once

#include <QVariantMap>
#include <QVector>

class SqliteConnection;
class Store;

class ProjectRepository final
{
public:
    QVector<QVariantMap> projects(bool include_archived = true);
    QVariantMap project(const QString &project_id);
    QString createProject(const QVariantMap &fields);
    bool updateProject(const QString &project_id, const QVariantMap &changes);
    bool setProjectArchived(const QString &project_id, bool archived);
    bool deleteProject(const QString &project_id);

    QVector<QVariantMap> volumes(const QString &project_id, bool include_archived = false);
    QVariantMap volume(const QString &volume_id);
    QString createVolume(const QString &project_id, const QVariantMap &fields);
    bool updateVolume(const QString &volume_id, const QVariantMap &changes);
    bool setVolumeArchived(const QString &volume_id, bool archived);
    bool deleteVolume(const QString &volume_id);
    // 将待删除卷的章节原子移至目标卷，再删除空卷；拒绝跨项目目标。
    bool moveChaptersAndDeleteVolume(const QString &volume_id,
                                     const QString &replacement_volume_id);

    // 在同一事务中创建项目和首卷；任一步失败都不留下半成品。
    bool createProjectWithFirstVolume(const QVariantMap &project_fields,
                                      const QVariantMap &volume_fields,
                                      QString &project_id, QString &volume_id);
    // 按给定 ID 顺序重排同一项目的卷；不允许缺失、重复或跨项目 ID。
    bool reorderVolumes(const QString &project_id, const QStringList &volume_ids);
    // 记录项目打开时间，并同步维护修改时间。
    bool markProjectOpened(const QString &project_id);

private:
    friend class Store;
    explicit ProjectRepository(SqliteConnection &connection);
    SqliteConnection &m_connection;
};
