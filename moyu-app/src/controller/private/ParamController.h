#pragma once

#include "controller/base/IController.h"
#include <QUrl>

class ParamController final : public IController
{
    Q_OBJECT
    Q_PROPERTY(QVariantList settings READ settings NOTIFY settingsChanged)
    Q_PROPERTY(QString error READ error NOTIFY errorChanged)
    Q_PROPERTY(QString filePath READ filePath CONSTANT)

public:
    explicit ParamController(ApplicationRuntime &runtime, QObject *parent = nullptr);

    QVariantList settings() const;
    QString error() const;
    QString filePath() const;

    Q_INVOKABLE QVariant value(const QString &module, const QString &name) const;
    Q_INVOKABLE QVariantMap setValue(const QString &module, const QString &name,
                                    const QVariant &value);
    Q_INVOKABLE QVariantMap resetValue(const QString &module, const QString &name);
    Q_INVOKABLE QVariantMap flush();
    Q_INVOKABLE QString localPath(const QUrl &url) const;

signals:
    void registryChanged();
    void settingsChanged();
    void valueChanged(const QString &module, const QString &name, const QVariant &value);
    void errorChanged();
};
