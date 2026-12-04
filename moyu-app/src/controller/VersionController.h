#pragma once

#include "IController.h"

#include <memory>

class VersionRepository;

class VersionController final : public IController
{
    Q_OBJECT
public:
    explicit VersionController(ApplicationRuntime &runtime, QObject *parent = nullptr);
    ~VersionController() override;

    Q_INVOKABLE QVariantMap versions(const QString &chapterId);
    Q_INVOKABLE QVariantMap version(const QString &versionId);
    Q_INVOKABLE QVariantMap createVersion(const QVariantMap &fields);
    Q_INVOKABLE QVariantMap updateVersion(const QVariantMap &record);
    Q_INVOKABLE QVariantMap deleteVersion(const QString &versionId);
    Q_INVOKABLE QVariantMap createSnapshot(const QString &chapterId, const QString &label,
                                           const QString &kind);
    Q_INVOKABLE QVariantMap compareVersions(const QString &leftId, const QString &rightId);
    Q_INVOKABLE QVariantMap restoreVersion(const QString &versionId);

private:
    VersionRepository &repository();
    std::unique_ptr<VersionRepository> m_repository;
};
