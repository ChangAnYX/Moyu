#pragma once

#include "service/store/base/IRepository.h"

#include "../../../generated/project.hpp"
#include "../../../generated/volume.hpp"

#include <QStringList>
#include <QVector>
#include <optional>

class RepositoryRuntime;
class ProjectController;

class ProjectRepository final : public IRepository
{
public:
    explicit ProjectRepository(RepositoryRuntime &runtime);
    QString error() const;

    bool setProjectArchived(const QString &project_id, bool archived);
    bool deleteProject(const QString &project_id);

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
    friend class ProjectController;
    QVector<moyu_generated::Project> projects(bool include_archived = true);
    std::optional<moyu_generated::Project> project(const QString &project_id);
    std::optional<moyu_generated::Project> createProject(moyu_generated::Project project);
    QVector<moyu_generated::Volume> volumes(const QString &project_id,
                                            bool include_archived = false);
    std::optional<moyu_generated::Volume> volume(const QString &volume_id);
    std::optional<moyu_generated::Volume> createVolume(moyu_generated::Volume volume);
};
