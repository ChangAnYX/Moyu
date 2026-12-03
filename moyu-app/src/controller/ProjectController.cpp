#include "ProjectController.h"

#include "service/store/ProjectRepository.h"

ProjectController::ProjectController(ProjectRepository &repository,
                                     ApplicationRuntime &runtime, QObject *parent)
    : QObject(parent), m_repository(repository), m_runtime(runtime)
{
}

QVariantList ProjectController::projects(bool includeArchived)
{
    const auto rows = m_repository.projects(includeArchived);
    QVariantList result;
    result.reserve(rows.size());
    for (const QVariantMap &row : rows)
        result.append(QVariant::fromValue(row));
    return result;
}

QVariantMap ProjectController::project(const QString &projectId)
{
    return m_repository.project(projectId);
}
