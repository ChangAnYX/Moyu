#include "paramsmoke.h"

#include "runtimer/ParamRuntime.h"

#include <QFile>
#include <QTemporaryDir>
#include <QDebug>

namespace {
bool check(bool condition, const char *description)
{
    if (!condition) qWarning() << "Param smoke failed:" << description;
    return condition;
}
}

bool runParamSmoke()
{
    QTemporaryDir directory;
    if (!check(directory.isValid(), "temporary directory")) return false;
    const QString path = directory.filePath(QStringLiteral("params.json"));

    ParamRuntime initial(path);
    if (!check(initial.registerModule(QStringLiteral("store"),
                   {{QStringLiteral("databasePath"), {QString{}}}}), "register store")
        || !check(initial.registerModule(QStringLiteral("editor"),
                   {{QStringLiteral("autosave"), {true}},
                    {QStringLiteral("interval"), {30, [](const QVariant &value) {
                         return value.toInt() > 0;
                     }}}}), "register editor")
        || !check(!initial.save(), "reject save before load")
        || !check(initial.load(), "load defaults")
        || !check(initial.value(QStringLiteral("editor"), QStringLiteral("autosave")).toBool(),
                  "default value")
        || !check(!initial.setValue(QStringLiteral("editor"), QStringLiteral("interval"), 0),
                  "reject invalid value")
        || !check(!initial.setValue(QStringLiteral("editor"), QStringLiteral("autosave"), 1),
                  "reject wrong type")
        || !check(initial.setValue(QStringLiteral("store"), QStringLiteral("databasePath"),
                                   QStringLiteral("project.sqlite")), "set store path")
        || !check(initial.setValue(QStringLiteral("editor"), QStringLiteral("interval"), 45),
                  "set editor interval")
        || !check(initial.save(), "save settings")) return false;

    ParamRuntime restored(path);
    if (!check(restored.load(), "load before registration")
        || !check(restored.registerModule(QStringLiteral("store"),
                   {{QStringLiteral("databasePath"), {QString{}}}}), "register restored store")
        || !check(restored.registerModule(QStringLiteral("editor"),
                   {{QStringLiteral("autosave"), {true}},
                    {QStringLiteral("interval"), {30}}}), "register restored editor")
        || !check(restored.value(QStringLiteral("store"), QStringLiteral("databasePath"))
                      == QStringLiteral("project.sqlite"), "persisted store path")
        || !check(restored.value(QStringLiteral("editor"), QStringLiteral("interval")).toInt()
                      == 45, "persisted editor interval")) return false;

    QFile file(path);
    if (!check(file.open(QIODevice::WriteOnly | QIODevice::Truncate), "open corrupt file")
        || !check(file.write("{broken") == 7, "write corrupt file")) return false;
    file.close();
    if (!check(!restored.load(), "reject corrupt file")
        || !check(!restored.save(), "do not overwrite corrupt file")) return false;
    return true;
}
