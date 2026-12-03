#pragma once

#include <QObject>
#include <QString>
#include <QVariantList>
#include <QVariantMap>

class ApplicationRuntime;
class ProjectRepository;

class ProjectController final : public QObject
{
    Q_OBJECT
public:
    ProjectController(ProjectRepository &repository, ApplicationRuntime &runtime,
                      QObject *parent = nullptr);

    Q_INVOKABLE QVariantList projects(bool includeArchived = true);
    Q_INVOKABLE QVariantMap project(const QString &projectId);

private:
    ProjectRepository &m_repository;
    ApplicationRuntime &m_runtime;
};
