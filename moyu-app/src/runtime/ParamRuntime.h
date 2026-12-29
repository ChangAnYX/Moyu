#pragma once

#include <QMap>
#include <QMetaType>
#include <QObject>
#include <QSet>
#include <QString>
#include <QTimer>
#include <QVariant>
#include <functional>

class ParamRuntime final : public QObject
{
    Q_OBJECT
public:
    enum class Editor { Auto, Color, FilePath, DirectoryPath, Choice };

    struct Parameter {
        QVariant defaultValue;
        std::function<bool(const QVariant &)> validate;
        Editor editor = Editor::Auto;
        QString label;
        QVariantList options;
        // Declare the storage type when defaultValue is invalid (no override).
        QMetaType valueType;
    };
    using Module = QMap<QString, Parameter>;

    explicit ParamRuntime(QString filePath = {}, QObject *parent = nullptr);
    ~ParamRuntime() override;

    bool registerModule(const QString &name, Module parameters);
    // Public settings can be added to an existing module after registerModule().
    bool registerSetting(const QString &module, const QString &name, Parameter parameter);
    bool isSetting(const QString &module, const QString &name) const;
    QVariantList settings() const;
    bool load();
    bool save();
    QVariant value(const QString &module, const QString &name) const;
    template <typename T>
    T get(const QString &module, const QString &name) const
    {
        return value(module, name).value<T>();
    }
    bool setValue(const QString &module, const QString &name, const QVariant &value);
    bool resetValue(const QString &module, const QString &name);
    bool hasStoredValue(const QString &module, const QString &name) const;
    QString error() const { return m_error; }
    const QString &filePath() const noexcept { return m_filePath; }

signals:
    void registryChanged();
    void valueChanged(const QString &module, const QString &name, const QVariant &value);
    void errorChanged();

private:
    void setError(const QString &message);
    void scheduleSave();

    bool normalize(const Parameter &parameter, const QVariant &input, QVariant &output) const;
    bool validateModule(const QString &name, const Module &parameters) const;
    bool validSetting(const Parameter &parameter) const;

    QString m_filePath;
    QString m_error;
    QMap<QString, Module> m_registry;
    QSet<QString> m_settingKeys;
    QVariantMap m_modules;
    QTimer m_saveTimer;
    bool m_dirty = false;
    QString m_saveError;
    bool m_loaded = false;
    bool m_unreadableFile = false;
};
