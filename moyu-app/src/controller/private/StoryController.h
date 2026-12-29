#pragma once

#include "controller/base/IController.h"

#include <memory>

class StoryRepository;

class StoryController final : public IController
{
    Q_OBJECT
public:
    static void registerEntity(GenericRepository &repo);

    explicit StoryController(ApplicationRuntime &runtime, QObject *parent = nullptr);
    ~StoryController() override;

    Q_INVOKABLE QVariantMap deletePersona(const QString &personaId);

    Q_INVOKABLE QVariantMap deleteLoreEntry(const QString &loreId);

    Q_INVOKABLE QVariantMap createRelation(const QVariantMap &fields);
    Q_INVOKABLE QVariantMap updateRelation(const QVariantMap &record);
    Q_INVOKABLE QVariantMap deleteRelation(const QString &relationId);
    Q_INVOKABLE QVariantMap relationTargets(const QString &projectId, const QString &kind);

private:
    StoryRepository &repository();
    std::unique_ptr<StoryRepository> m_repository;
};
