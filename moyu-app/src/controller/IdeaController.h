#pragma once

#include "IController.h"

#include <memory>

class IdeaRepository;

class IdeaController final : public IController
{
    Q_OBJECT

public:
    static void registerEntity(GenericRepository& repo);

    explicit IdeaController(ApplicationRuntime &runtime, QObject *parent = nullptr);
    ~IdeaController() override;


    Q_INVOKABLE QVariantMap deleteIdea(const QString &ideaId);

    Q_INVOKABLE QVariantMap usages(const QString &ideaId);
    Q_INVOKABLE QVariantMap recordUsage(const QVariantMap &fields);
    Q_INVOKABLE QVariantMap deleteUsage(const QString &usageId);
    Q_INVOKABLE QVariantMap revokeUsage(const QString &usageId);

private:
    IdeaRepository &repository();
    std::unique_ptr<IdeaRepository> m_repository;
};
