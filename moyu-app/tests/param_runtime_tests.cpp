#include "runtime/ParamRuntime.h"

#include <QCoreApplication>
#include <QDebug>
#include <QTemporaryDir>

namespace {
bool check(bool condition, const char *message)
{
    if (!condition) qCritical() << message;
    return condition;
}
}

int main(int argc, char *argv[])
{
    QCoreApplication app(argc, argv);
    QTemporaryDir directory;
    if (!check(directory.isValid(), "temporary directory")) return 1;
    const QString path = directory.filePath(QStringLiteral("params.json"));

    ParamRuntime params(path);
    const auto themeId = QStringLiteral("themeId");
    const auto theme = QStringLiteral("theme");
    const auto color = QStringLiteral("accent");
    if (!check(params.registerModule(theme, {{QStringLiteral("internal"), {true}}}),
               "internal module registration")
        || !check(params.registerSetting(theme, themeId,
                    {QStringLiteral("dark"), {}, ParamRuntime::Editor::Choice,
                     QStringLiteral("主题"), {QStringLiteral("dark"), QStringLiteral("light")}}),
                  "choice registration")
        || !check(params.registerSetting(theme, color,
                    {QStringLiteral("#aabbcc"), {}, ParamRuntime::Editor::Color}),
                  "color registration")
        || !check(params.registerSetting(QStringLiteral("editor"), QStringLiteral("autosave"),
                    {true}), "automatic editor registration")
        || !check(!params.registerSetting(theme, color, {QStringLiteral("#000000")}),
                  "duplicate registration rejected")
        || !check(!params.registerSetting(theme, QStringLiteral("badColor"),
                    {true, {}, ParamRuntime::Editor::Color}),
                  "incompatible editor rejected")
        || !check(!params.registerSetting(theme, QStringLiteral("badChoice"),
                    {QStringLiteral("dark"), {}, ParamRuntime::Editor::Choice,
                     {}, {QStringLiteral("light")}}), "missing default choice rejected"))
        return 1;

    const QVariantList settings = params.settings();
    if (!check(settings.size() == 3, "only public settings are listed")
        || !check(settings.at(0).toMap().value(QStringLiteral("editor")) == QStringLiteral("boolean"),
                  "automatic boolean editor")
        || !check(settings.at(1).toMap().value(QStringLiteral("editor")) == QStringLiteral("color"),
                  "color editor")
        || !check(settings.at(2).toMap().value(QStringLiteral("label")) == QStringLiteral("主题"),
                  "explicit label")) return 1;

    if (!check(params.load(), "load defaults")
        || !check(!params.setValue(theme, themeId, QStringLiteral("other")),
                  "invalid choice rejected")
        || !check(!params.setValue(theme, color, QStringLiteral("red")),
                  "invalid color rejected")
        || !check(params.setValue(theme, color, QStringLiteral("#112233")),
                  "valid color accepted")
        || !check(params.setValue(theme, themeId, QStringLiteral("light")),
                  "valid choice accepted")
        || !check(params.save(), "save settings")) return 1;

    ParamRuntime restored(path);
    if (!check(restored.load(), "load before registration")
        || !check(restored.registerSetting(theme, color,
                    {QStringLiteral("#aabbcc"), {}, ParamRuntime::Editor::Color}),
                  "register color after load")
        || !check(restored.registerSetting(theme, themeId,
                    {QStringLiteral("dark"), {}, ParamRuntime::Editor::Choice,
                     {}, {QStringLiteral("dark"), QStringLiteral("light")}}),
                  "register choice after load")
        || !check(restored.value(theme, color) == QStringLiteral("#112233"),
                  "persisted color")
        || !check(restored.value(theme, themeId) == QStringLiteral("light"),
                  "persisted choice")) return 1;
    return 0;
}
