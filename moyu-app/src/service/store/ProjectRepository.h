#pragma once

#include "../../../generated/project.hpp"
#include "../../../generated/volume.hpp"

#include <QStringList>
#include <QVector>
#include <optional>

class SqliteConnection;

class ProjectRepository final
{
public:
    ProjectRepository();
    QString error() const;

    QVector<moyu_generated::Project> projects(bool include_archived = true);
    std::optional<moyu_generated::Project> project(const QString &project_id);
    std::optional<moyu_generated::Project> createProject(moyu_generated::Project project);
    bool updateProject(const moyu_generated::Project &project);
    bool setProjectArchived(const QString &project_id, bool archived);
    bool deleteProject(const QString &project_id);

    QVector<moyu_generated::Volume> volumes(const QString &project_id,
                                             bool include_archived = false);
    std::optional<moyu_generated::Volume> volume(const QString &volume_id);
    std::optional<moyu_generated::Volume> createVolume(moyu_generated::Volume volume);
    bool updateVolume(const moyu_generated::Volume &volume);
    bool setVolumeArchived(const QString &volume_id, bool archived);
    bool deleteVolume(const QString &volume_id);

    bool createProjectWithFirstVolume(moyu_generated::Project project,
                                      moyu_generated::Volume volume,
                                      moyu_generated::Project &created_project,
                                      moyu_generated::Volume &created_volume);
    bool reorderVolumes(const QString &project_id, const QStringList &volume_ids);
    bool markProjectOpened(const QString &project_id);
    bool moveChaptersAndDeleteVolume(const QString &volume_id,
                                     const QString &replacement_volume_id);

private:
    SqliteConnection &m_connection;
};
