#pragma once

#include "IController.h"

#include <QObject>
#include <QString>
#include <QVariantList>
#include <QVariantMap>
#include <memory>

class ApplicationRuntime;
class ProjectRepository;

class ProjectController final : public IController
{
    Q_OBJECT
public:
    explicit ProjectController(ApplicationRuntime &runtime, QObject *parent = nullptr);
    ~ProjectController() override;

    Q_INVOKABLE QVariantMap projects(bool includeArchived = false);
    Q_INVOKABLE QVariantMap project(const QString &projectId);
    Q_INVOKABLE QVariantMap createProject(const QVariantMap &fields);
    Q_INVOKABLE QVariantMap updateProject(const QVariantMap &record);
    Q_INVOKABLE QVariantMap setProjectArchived(const QString &projectId, bool archived);
    Q_INVOKABLE QVariantMap deleteProject(const QString &projectId);

    Q_INVOKABLE QVariantMap volumes(const QString &projectId, bool includeArchived = false);
    Q_INVOKABLE QVariantMap volume(const QString &volumeId);
    Q_INVOKABLE QVariantMap createVolume(const QVariantMap &fields);
    Q_INVOKABLE QVariantMap updateVolume(const QVariantMap &record);
    Q_INVOKABLE QVariantMap setVolumeArchived(const QString &volumeId, bool archived);
    Q_INVOKABLE QVariantMap deleteVolume(const QString &volumeId);

    Q_INVOKABLE QVariantMap createProjectWithFirstVolume(
        const QVariantMap &projectFields, const QVariantMap &volumeFields);
    Q_INVOKABLE QVariantMap reorderVolumes(const QString &projectId, const QStringList &volumeIds);
    Q_INVOKABLE QVariantMap markProjectOpened(const QString &projectId);
    Q_INVOKABLE QVariantMap moveChaptersAndDeleteVolume(
        const QString &volumeId, const QString &replacementVolumeId);

signals:
    void projectsChanged();
    void volumesChanged(const QString &projectId);

private:
    ProjectRepository &repository();
    std::unique_ptr<ProjectRepository> m_repository;
};
