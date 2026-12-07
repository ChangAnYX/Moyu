#include <QCoreApplication>
#include <QJSValue>
#include <QQmlComponent>
#include <QQmlEngine>
#include <QUrl>
#include <QVariantList>
#include <QVariantMap>

#include <cstdio>
#include <memory>

class GenericControllerMock final : public QObject
{
    Q_OBJECT
public:
    int calls = 0;

    Q_INVOKABLE QVariantMap list(const QString &entity, const QVariantMap &request)
    {
        if (entity != QLatin1String("projects")) return {};
        ++calls;
        const int offset = request.value(QStringLiteral("offset")).toInt();
        QVariantList rows;
        if (offset < 3)
            rows.append(QVariantMap{{QStringLiteral("id"),
                                     QStringLiteral("project-%1").arg(offset)}});
        return {{QStringLiteral("code"), 200},
                {QStringLiteral("data"), QVariantMap{{QStringLiteral("rows"), rows},
                                                        {QStringLiteral("total"), qint64(3)}}}};
    }
};

int main(int argc, char *argv[])
{
    QCoreApplication app(argc, argv);
    GenericControllerMock controller;
    QQmlEngine engine;
    QQmlEngine::setObjectOwnership(&controller, QQmlEngine::CppOwnership);
    qmlRegisterSingletonInstance("MoyuApp", 1, 0, "GenericController", &controller);
    qmlRegisterSingletonType(QUrl::fromLocalFile(QStringLiteral(ENTITY_API_FILE)),
                             "MoyuApp", 1, 0, "EntityAPI");
    qmlRegisterSingletonType(QUrl::fromLocalFile(QStringLiteral(DATA_CHANGES_FILE)),
                             "MoyuApp", 1, 0, "DataChanges");
    QQmlComponent component(&engine);
    component.setData("import QtQml\nimport MoyuApp 1.0\n"
                      "QtObject { property var api: EntityAPI }", QUrl());
    if (component.status() != QQmlComponent::Ready) {
        std::fprintf(stderr, "Entity API fixture failed: %s\n",
                     qPrintable(component.errorString()));
        return 1;
    }
    std::unique_ptr<QObject> root(component.create());
    QObject *api = root ? root->property("api").value<QObject *>() : nullptr;
    if (!api) return 1;
    QJSValue object = engine.newQObject(api);
    QJSValue result = object.property("listAll").callWithInstance(
        object, {QStringLiteral("projects"), engine.evaluate("({ fields: ['id'] })")});
    if (result.isError() || result.property("total").toInt() != 3
        || result.property("rows").property("length").toInt() != 3
        || result.property("rows").property(2).property("id").toString()
               != QLatin1String("project-2")
        || controller.calls != 3) {
        std::fprintf(stderr, "Entity API pagination failed: %s\n",
                     qPrintable(result.toString()));
        return 1;
    }
    return 0;
}

#include "entity_api_tests.moc"
