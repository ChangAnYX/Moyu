#pragma once

#include "controller/base/IController.h"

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
    static void registerEntity(GenericRepository &repo);

    explicit ProjectController(ApplicationRuntime &runtime, QObject *parent = nullptr);
    ~ProjectController() override;

    Q_INVOKABLE QVariantMap setProjectArchived(const QString &projectId, bool archived);
    Q_INVOKABLE QVariantMap deleteProject(const QString &projectId);

    Q_INVOKABLE QVariantMap deleteVolume(const QString &volumeId);

    Q_INVOKABLE QVariantMap createProjectWithFirstVolume(
        const QVariantMap &projectFields, const QVariantMap &volumeFields);
    Q_INVOKABLE QVariantMap createVolume(const QString &projectId, const QString &title);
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
