#pragma once

#include "IController.h"

#include <memory>

class StoryRepository;

class StoryController final : public IController
{
    Q_OBJECT
public:
    explicit StoryController(ApplicationRuntime &runtime, QObject *parent = nullptr);
    ~StoryController() override;

    Q_INVOKABLE QVariantMap personas(const QString &projectId, bool includeArchived = false);
    Q_INVOKABLE QVariantMap persona(const QString &personaId);
    Q_INVOKABLE QVariantMap createPersona(const QVariantMap &fields);
    Q_INVOKABLE QVariantMap updatePersona(const QVariantMap &record);
    Q_INVOKABLE QVariantMap setPersonaArchived(const QString &personaId, bool archived);
    Q_INVOKABLE QVariantMap deletePersona(const QString &personaId);

    Q_INVOKABLE QVariantMap loreEntries(const QString &projectId, bool includeArchived = false);
    Q_INVOKABLE QVariantMap loreEntry(const QString &loreId);
    Q_INVOKABLE QVariantMap createLoreEntry(const QVariantMap &fields);
    Q_INVOKABLE QVariantMap updateLoreEntry(const QVariantMap &record);
    Q_INVOKABLE QVariantMap setLoreEntryArchived(const QString &loreId, bool archived);
    Q_INVOKABLE QVariantMap deleteLoreEntry(const QString &loreId);

    Q_INVOKABLE QVariantMap relations(const QString &projectId, bool includeArchived = false);
    Q_INVOKABLE QVariantMap relation(const QString &relationId);
    Q_INVOKABLE QVariantMap createRelation(const QVariantMap &fields);
    Q_INVOKABLE QVariantMap updateRelation(const QVariantMap &record);
    Q_INVOKABLE QVariantMap setRelationArchived(const QString &relationId, bool archived);
    Q_INVOKABLE QVariantMap deleteRelation(const QString &relationId);
    Q_INVOKABLE QVariantMap relationTargets(const QString &projectId, const QString &kind);

private:
    StoryRepository &repository();
    std::unique_ptr<StoryRepository> m_repository;
};
