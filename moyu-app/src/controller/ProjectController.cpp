#include "ProjectController.h"

#include "runtimer/ApplicationRuntime.h"
#include "service/store/ProjectRepository.h"

#include <stdexcept>

using moyu_generated::Project;
using moyu_generated::Volume;

ProjectController::ProjectController(ApplicationRuntime &runtime, QObject *parent)
    : IController(runtime, parent)
{
}

ProjectController::~ProjectController() = default;

ProjectRepository &ProjectController::repository()
{
    if (!m_repository) m_repository = std::make_unique<ProjectRepository>();
    return *m_repository;
}

QVariantMap ProjectController::projects(bool includeArchived)
{
    try {
        const auto rows = repository().projects(includeArchived);
        QVariantList data;
        data.reserve(rows.size());
        for (const Project &row : rows) data.append(row.toVarMap());
        return reply(ResponseCode::Ok, data);
    } catch (const std::exception &error) {
        m_runtime.log().error(QString::fromUtf8(error.what()));
        return reply(ResponseCode::StorageError, {}, QString::fromUtf8(error.what()));
    }
}

QVariantMap ProjectController::project(const QString &projectId)
{
    try {
        const auto row = repository().project(projectId);
        return row ? reply(ResponseCode::Ok, row->toVarMap())
                   : reply(ResponseCode::NotFound, {}, QStringLiteral("Project not found"));
    } catch (const std::exception &error) {
        m_runtime.log().error(QString::fromUtf8(error.what()));
        return reply(ResponseCode::StorageError, {}, QString::fromUtf8(error.what()));
    }
}

QVariantMap ProjectController::createProject(const QVariantMap &fields)
{
    try {
        const auto row = repository().createProject(createInput<Project>(
            fields, {"id", "title", "genre", "theme", "pov", "writing_style",
                     "synopsis", "ai_rules", "master_outline", "writing_status"}));
        if (!row) {
            const QString error = repository().error();
            return reply(error.isEmpty() ? ResponseCode::BadRequest : ResponseCode::StorageError, {},
                         error.isEmpty() ? QStringLiteral("Invalid project") : error);
        }
        emit projectsChanged();
        emit changed();
        return reply(ResponseCode::Ok, row->toVarMap());
    } catch (const std::invalid_argument &error) {
        return reply(ResponseCode::BadRequest, {}, QString::fromUtf8(error.what()));
    } catch (const std::exception &error) {
        m_runtime.log().error(QString::fromUtf8(error.what()));
        return reply(ResponseCode::StorageError, {}, QString::fromUtf8(error.what()));
    }
}

QVariantMap ProjectController::updateProject(const QVariantMap &record)
{
    try {
        const Project value = Project::fromVarMap(record);
        if (value.id.isEmpty())
            return reply(ResponseCode::BadRequest, {}, QStringLiteral("Project id is required"));
        if (!repository().project(value.id))
            return reply(ResponseCode::NotFound, {}, QStringLiteral("Project not found"));
        if (!repository().updateProject(value)) {
            const QString error = repository().error();
            return reply(error.isEmpty() ? ResponseCode::BadRequest : ResponseCode::StorageError, {},
                         error.isEmpty() ? QStringLiteral("Invalid project") : error);
        }
        emit projectsChanged();
        emit changed();
        return reply(ResponseCode::Ok, repository().project(value.id)->toVarMap());
    } catch (const std::invalid_argument &error) {
        return reply(ResponseCode::BadRequest, {}, QString::fromUtf8(error.what()));
    } catch (const std::exception &error) {
        m_runtime.log().error(QString::fromUtf8(error.what()));
        return reply(ResponseCode::StorageError, {}, QString::fromUtf8(error.what()));
    }
}

QVariantMap ProjectController::setProjectArchived(const QString &projectId, bool archived)
{
    try {
        const auto row = repository().project(projectId);
        if (!row)
            return reply(ResponseCode::NotFound, {}, QStringLiteral("Project not found"));
        if (archived && !row->is_archive && repository().projects(false).size() <= 1)
            return reply(ResponseCode::BadRequest, {}, QStringLiteral("At least one active project is required"));
        if (!repository().setProjectArchived(projectId, archived))
            return reply(ResponseCode::StorageError, {}, repository().error());
        emit projectsChanged();
        emit changed();
        return reply(ResponseCode::Ok, repository().project(projectId)->toVarMap());
    } catch (const std::exception &error) {
        m_runtime.log().error(QString::fromUtf8(error.what()));
        return reply(ResponseCode::StorageError, {}, QString::fromUtf8(error.what()));
    }
}

QVariantMap ProjectController::deleteProject(const QString &projectId)
{
    try {
        const auto row = repository().project(projectId);
        if (!row)
            return reply(ResponseCode::NotFound, {}, QStringLiteral("Project not found"));
        if (!row->is_archive && repository().projects(false).size() <= 1)
            return reply(ResponseCode::BadRequest, {}, QStringLiteral("At least one active project is required"));
        if (!repository().deleteProject(projectId))
            return reply(ResponseCode::StorageError, {}, repository().error());
        emit projectsChanged();
        emit changed();
        return reply(ResponseCode::Ok, QVariantMap{{QStringLiteral("id"), projectId}});
    } catch (const std::exception &error) {
        m_runtime.log().error(QString::fromUtf8(error.what()));
        return reply(ResponseCode::StorageError, {}, QString::fromUtf8(error.what()));
    }
}

QVariantMap ProjectController::volumes(const QString &projectId, bool includeArchived)
{
    try {
        const auto rows = repository().volumes(projectId, includeArchived);
        QVariantList data;
        data.reserve(rows.size());
        for (const Volume &row : rows) data.append(row.toVarMap());
        return reply(ResponseCode::Ok, data);
    } catch (const std::exception &error) {
        m_runtime.log().error(QString::fromUtf8(error.what()));
        return reply(ResponseCode::StorageError, {}, QString::fromUtf8(error.what()));
    }
}

QVariantMap ProjectController::volume(const QString &volumeId)
{
    try {
        const auto row = repository().volume(volumeId);
        return row ? reply(ResponseCode::Ok, row->toVarMap())
                   : reply(ResponseCode::NotFound, {}, QStringLiteral("Volume not found"));
    } catch (const std::exception &error) {
        m_runtime.log().error(QString::fromUtf8(error.what()));
        return reply(ResponseCode::StorageError, {}, QString::fromUtf8(error.what()));
    }
}

QVariantMap ProjectController::createVolume(const QVariantMap &fields)
{
    try {
        const auto row = repository().createVolume(createInput<Volume>(
            fields, {"id", "project_id", "title", "outline_text"}));
        if (!row) {
            const QString error = repository().error();
            return reply(error.isEmpty() ? ResponseCode::BadRequest : ResponseCode::StorageError, {},
                         error.isEmpty() ? QStringLiteral("Invalid volume") : error);
        }
        emit volumesChanged(row->project_id);
        emit changed();
        return reply(ResponseCode::Ok, row->toVarMap());
    } catch (const std::invalid_argument &error) {
        return reply(ResponseCode::BadRequest, {}, QString::fromUtf8(error.what()));
    } catch (const std::exception &error) {
        m_runtime.log().error(QString::fromUtf8(error.what()));
        return reply(ResponseCode::StorageError, {}, QString::fromUtf8(error.what()));
    }
}

QVariantMap ProjectController::updateVolume(const QVariantMap &record)
{
    try {
        const Volume value = Volume::fromVarMap(record);
        if (value.id.isEmpty())
            return reply(ResponseCode::BadRequest, {}, QStringLiteral("Volume id is required"));
        if (!repository().volume(value.id))
            return reply(ResponseCode::NotFound, {}, QStringLiteral("Volume not found"));
        if (!repository().updateVolume(value)) {
            const QString error = repository().error();
            return reply(error.isEmpty() ? ResponseCode::BadRequest : ResponseCode::StorageError, {},
                         error.isEmpty() ? QStringLiteral("Invalid volume") : error);
        }
        emit volumesChanged(value.project_id);
        emit changed();
        return reply(ResponseCode::Ok, repository().volume(value.id)->toVarMap());
    } catch (const std::invalid_argument &error) {
        return reply(ResponseCode::BadRequest, {}, QString::fromUtf8(error.what()));
    } catch (const std::exception &error) {
        m_runtime.log().error(QString::fromUtf8(error.what()));
        return reply(ResponseCode::StorageError, {}, QString::fromUtf8(error.what()));
    }
}

QVariantMap ProjectController::setVolumeArchived(const QString &volumeId, bool archived)
{
    try {
        const auto old = repository().volume(volumeId);
        if (!old) return reply(ResponseCode::NotFound, {}, QStringLiteral("Volume not found"));
        if (!repository().setVolumeArchived(volumeId, archived))
            return reply(ResponseCode::StorageError, {}, repository().error());
        emit volumesChanged(old->project_id);
        emit changed();
        return reply(ResponseCode::Ok, repository().volume(volumeId)->toVarMap());
    } catch (const std::exception &error) {
        m_runtime.log().error(QString::fromUtf8(error.what()));
        return reply(ResponseCode::StorageError, {}, QString::fromUtf8(error.what()));
    }
}

QVariantMap ProjectController::deleteVolume(const QString &volumeId)
{
    try {
        const auto old = repository().volume(volumeId);
        if (!old) return reply(ResponseCode::NotFound, {}, QStringLiteral("Volume not found"));
        if (!repository().deleteVolume(volumeId))
            return reply(ResponseCode::StorageError, {}, repository().error());
        emit volumesChanged(old->project_id);
        emit changed();
        return reply(ResponseCode::Ok, QVariantMap{{QStringLiteral("id"), volumeId}});
    } catch (const std::exception &error) {
        m_runtime.log().error(QString::fromUtf8(error.what()));
        return reply(ResponseCode::StorageError, {}, QString::fromUtf8(error.what()));
    }
}

QVariantMap ProjectController::createProjectWithFirstVolume(
    const QVariantMap &projectFields, const QVariantMap &volumeFields)
{
    try {
        Project createdProject;
        Volume createdVolume;
        if (!repository().createProjectWithFirstVolume(
                createInput<Project>(projectFields,
                                     {"id", "title", "genre", "theme", "pov",
                                      "writing_style", "synopsis", "ai_rules",
                                      "master_outline", "writing_status"}),
                createInput<Volume>(volumeFields,
                                    {"id", "project_id", "title", "outline_text"}),
                createdProject, createdVolume)) {
            const QString error = repository().error();
            return reply(error.isEmpty() ? ResponseCode::BadRequest : ResponseCode::StorageError, {},
                         error.isEmpty() ? QStringLiteral("Invalid project or volume") : error);
        }
        emit projectsChanged();
        emit volumesChanged(createdProject.id);
        emit changed();
        return reply(ResponseCode::Ok, QVariantMap{{QStringLiteral("project"), createdProject.toVarMap()},
                                      {QStringLiteral("volume"), createdVolume.toVarMap()}});
    } catch (const std::invalid_argument &error) {
        return reply(ResponseCode::BadRequest, {}, QString::fromUtf8(error.what()));
    } catch (const std::exception &error) {
        m_runtime.log().error(QString::fromUtf8(error.what()));
        return reply(ResponseCode::StorageError, {}, QString::fromUtf8(error.what()));
    }
}

QVariantMap ProjectController::reorderVolumes(const QString &projectId, const QStringList &volumeIds)
{
    try {
        if (!repository().project(projectId))
            return reply(ResponseCode::NotFound, {}, QStringLiteral("Project not found"));
        if (!repository().reorderVolumes(projectId, volumeIds)) {
            const QString error = repository().error();
            return reply(error.isEmpty() ? ResponseCode::BadRequest : ResponseCode::StorageError, {},
                         error.isEmpty() ? QStringLiteral("Invalid volume order") : error);
        }
        emit volumesChanged(projectId);
        emit changed();
        return reply(ResponseCode::Ok);
    } catch (const std::exception &error) {
        m_runtime.log().error(QString::fromUtf8(error.what()));
        return reply(ResponseCode::StorageError, {}, QString::fromUtf8(error.what()));
    }
}

QVariantMap ProjectController::markProjectOpened(const QString &projectId)
{
    try {
        if (!repository().project(projectId))
            return reply(ResponseCode::NotFound, {}, QStringLiteral("Project not found"));
        if (!repository().markProjectOpened(projectId))
            return reply(ResponseCode::StorageError, {}, repository().error());
        emit projectsChanged();
        emit changed();
        return reply(ResponseCode::Ok, repository().project(projectId)->toVarMap());
    } catch (const std::exception &error) {
        m_runtime.log().error(QString::fromUtf8(error.what()));
        return reply(ResponseCode::StorageError, {}, QString::fromUtf8(error.what()));
    }
}

QVariantMap ProjectController::moveChaptersAndDeleteVolume(
    const QString &volumeId, const QString &replacementVolumeId)
{
    try {
        const auto old = repository().volume(volumeId);
        if (!old) return reply(ResponseCode::NotFound, {}, QStringLiteral("Volume not found"));
        if (!repository().moveChaptersAndDeleteVolume(volumeId, replacementVolumeId)) {
            const QString error = repository().error();
            return reply(error.isEmpty() ? ResponseCode::BadRequest : ResponseCode::StorageError, {},
                         error.isEmpty() ? QStringLiteral("Invalid replacement volume") : error);
        }
        emit volumesChanged(old->project_id);
        emit changed();
        return reply(ResponseCode::Ok);
    } catch (const std::exception &error) {
        m_runtime.log().error(QString::fromUtf8(error.what()));
        return reply(ResponseCode::StorageError, {}, QString::fromUtf8(error.what()));
    }
}
