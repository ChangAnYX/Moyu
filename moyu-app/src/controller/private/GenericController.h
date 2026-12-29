#pragma once

#include "controller/base/IController.h"

class GenericRepository;

class GenericController final : public IController
{
    Q_OBJECT
public:
    explicit GenericController(ApplicationRuntime &runtime, GenericRepository &repository,
                               QObject *parent = nullptr);

    Q_INVOKABLE QVariantMap entities();
    Q_INVOKABLE QVariantMap describe(const QString &entity);
    Q_INVOKABLE QVariantMap list(const QString &entity, const QVariantMap &request = {});
    Q_INVOKABLE QVariantMap get(const QString &entity, const QString &id,
                                const QVariantMap &scope = {});
    Q_INVOKABLE QVariantMap create(const QString &entity, const QVariantMap &fields,
                                   const QVariantMap &scope = {});
    Q_INVOKABLE QVariantMap update(const QString &entity, const QString &id,
                                   const QVariantMap &fields, const QVariantMap &scope = {});
    Q_INVOKABLE QVariantMap setArchived(const QString &entity, const QString &id, bool archived,
                                        const QVariantMap &scope = {});
    Q_INVOKABLE QVariantMap remove(const QString &entity, const QString &id,
                                   const QVariantMap &scope = {});

signals:
    void entityChanged(const QString &entity);

private:
    GenericRepository &m_repository;
};
