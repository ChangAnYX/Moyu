#pragma once

#include "IController.h"

#include <memory>

class IdeaRepository;
namespace moyu_generated { struct Idea; }

class IdeaController final : public IController
{
    Q_OBJECT
public:
    explicit IdeaController(ApplicationRuntime &runtime, QObject *parent = nullptr);
    ~IdeaController() override;

    // {id, title}
    Q_INVOKABLE QVariantMap ideas(const QString &filtrate = {}, bool onlyArchived = false);
    Q_INVOKABLE QVariantMap idea(const QString &ideaId);

    Q_INVOKABLE QVariantMap createIdea(const QVariantMap &fields);
    Q_INVOKABLE QVariantMap updateIdea(const QVariantMap &record);
    Q_INVOKABLE QVariantMap setIdeaArchived(const QString &ideaId, bool archived);

    Q_INVOKABLE QVariantMap deleteIdea(const QString &ideaId);

    Q_INVOKABLE QVariantMap usages(const QString &ideaId, bool includeArchived = false);
    Q_INVOKABLE QVariantMap recordUsage(const QVariantMap &fields);
    Q_INVOKABLE QVariantMap deleteUsage(const QString &usageId);
    Q_INVOKABLE QVariantMap revokeUsage(const QString &usageId);

private:
    IdeaRepository &repository();
    QStringList tagsInput(const QVariantMap &record) const;
    QVariantMap ideaOutput(const moyu_generated::Idea &idea);
    std::unique_ptr<IdeaRepository> m_repository;
};
