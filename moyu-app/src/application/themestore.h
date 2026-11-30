#pragma once

#include <QObject>
#include <QTimer>
#include <QVariantMap>
#include <QtQmlIntegration/qqmlintegration.h>

class QQmlEngine;
class QJSEngine;

class ThemeStore final : public QObject
{
    Q_OBJECT
    Q_PROPERTY(QVariantMap config READ config NOTIFY configChanged)
    Q_PROPERTY(QString filePath READ filePath CONSTANT)
    Q_PROPERTY(QString error READ error NOTIFY errorChanged)
public:
    explicit ThemeStore(const QString &filePath = {}, QObject *parent = nullptr);
    ~ThemeStore() override;

    QVariantMap config() const { return m_config; }
    QString filePath() const { return m_filePath; }
    QString error() const { return m_error; }

    Q_INVOKABLE bool setStyleId(const QString &value);
    Q_INVOKABLE bool setThemeId(const QString &value);
    Q_INVOKABLE bool setColor(const QString &scope, const QString &name, const QString &value);
    Q_INVOKABLE bool setMetric(const QString &scope, const QString &name, int value);
    Q_INVOKABLE void resetColors();
    Q_INVOKABLE void resetOverrides();
    Q_INVOKABLE bool flush();

signals:
    void configChanged();
    void errorChanged();

private:
    void load(bool migrateLegacy);
    void setError(const QString &message);
    void scheduleSave();

    QVariantMap m_config;
    QString m_filePath;
    QString m_error;
    QTimer m_saveTimer;
    bool m_dirty = false;
    bool m_unreadableFile = false;
};

struct ThemeStoreQml
{
    Q_GADGET
    QML_FOREIGN(ThemeStore)
    QML_NAMED_ELEMENT(ThemeStore)
    QML_SINGLETON
public:
    static ThemeStore *instance;
    static ThemeStore *create(QQmlEngine *engine, QJSEngine *scriptEngine);
};
