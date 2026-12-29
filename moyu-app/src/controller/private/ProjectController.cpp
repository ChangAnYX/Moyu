#include "ProjectController.h"

#include "controller/base/EntityRegistration.h"
#include "runtime/ApplicationRuntime.h"
#include "service/store/ProjectRepository.h"

#include <stdexcept>

using moyu_generated::Project;
using moyu_generated::Volume;

void ProjectController::registerEntity(GenericRepository &repo)
{
    EntityConfigBuilder("projects")
        .fields({"id", "is_archive", "archived_at_ms", "last_opened_at_ms",
                 "created_at_ms", "updated_at_ms"}, false, false, true)
        .fields({"title", "genre", "theme", "pov", "writing_style", "synopsis",
                 "ai_rules", "master_outline", "target_word_count", "writing_status"},
                false, true, true)
        .fields({"sort_order"}, false, false, true)
        .label("title", tr("书名"))
        .label("synopsis", tr("作品简介"))
        .sortFields({"id", "title", "sort_order", "last_opened_at_ms", "created_at_ms"})
        .registerAs(repo, "projects");

    EntityConfigBuilder("volumes", "project_id")
        .fields({"id", "project_id", "is_archive", "archived_at_ms",
                 "created_at_ms", "updated_at_ms"}, false, false, true)
        .fields({"title", "outline_text"}, false, true, true)
        .fields({"sort_order"}, false, false, true)
        .label("title", tr("卷名"))
        .label("outline_text", tr("卷大纲"))
        .sortFields({"id", "title", "sort_order"})
        .registerAs(repo, "volumes");
}

ProjectController::ProjectController(ApplicationRuntime &runtime, QObject *parent)
    : IController(runtime, parent)
{
}

ProjectController::~ProjectController() = default;

ProjectRepository &ProjectController::repository()
{
    if (!m_repository) m_repository = std::make_unique<ProjectRepository>(repositoryRuntime());
    return *m_repository;
}

QVariantMap ProjectController::createVolume(const QString &projectId, const QString &title)
{
    try {
        Volume input;
        input.project_id = projectId;
        input.title = title;
        const auto created = repository().createVolume(input);
        if (!created) {
            const QString error = repository().error();
            return reply(error.isEmpty() ? ResponseCode::BadRequest : ResponseCode::StorageError, {},
                         error.isEmpty() ? QStringLiteral("Invalid project or volume title") : error);
        }
        emit volumesChanged(projectId);
        emit changed();
        return reply(ResponseCode::Ok, created->toVarMap());
    } catch (const std::exception &error) { return failure(error); }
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
