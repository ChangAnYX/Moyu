#pragma once

#include <QMap>
#include <QString>
#include <QVariant>
#include <functional>

class ParamRuntime final
{
public:
    struct Parameter {
        QVariant defaultValue;
        std::function<bool(const QVariant &)> validate;
    };
    using Module = QMap<QString, Parameter>;

    explicit ParamRuntime(QString filePath = {});

    bool registerModule(const QString &name, Module parameters);
    bool load();
    bool save();
    QVariant value(const QString &module, const QString &name) const;
    template <typename T>
    T get(const QString &module, const QString &name) const
    {
        return value(module, name).value<T>();
    }
    bool setValue(const QString &module, const QString &name, const QVariant &value);
    QString error() const { return m_error; }
    const QString &filePath() const noexcept { return m_filePath; }

private:
    bool normalize(const Parameter &parameter, const QVariant &input, QVariant &output) const;
    bool validateModule(const QString &name, const Module &parameters) const;

    QString m_filePath;
    QString m_error;
    QMap<QString, Module> m_registry;
    QVariantMap m_modules;
    bool m_loaded = false;
    bool m_unreadableFile = false;
};
