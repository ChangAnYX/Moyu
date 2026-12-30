#include <QGuiApplication>
#include <QQmlApplicationEngine>
#include <QUrl>
#include <QDir>
#include <QImage>
#include <QQmlContext>
#include <QStandardPaths>
#include <QUuid>

class PlaygroundImages : public QObject
{
    Q_OBJECT
public:
    Q_INVOKABLE QUrl store(const QImage &image) const {
        const QString base = QStandardPaths::writableLocation(QStandardPaths::AppLocalDataLocation);
        if (base.isEmpty() || image.isNull() || !QDir(base).mkpath("images")) return {};
        const auto path = base + "/images/" + QUuid::createUuid().toString(QUuid::WithoutBraces) + ".png";
        return image.save(path) ? QUrl::fromLocalFile(path) : QUrl{};
    }
};

int main(int argc, char *argv[])
{
    QGuiApplication app(argc, argv);
    PlaygroundImages images;
    QQmlApplicationEngine engine;
    engine.rootContext()->setContextProperty("playgroundImages",&images);
    engine.load(QUrl(QStringLiteral("qrc:/qt/qml/MarkdownKit/Playground/Main.qml")));
    if (engine.rootObjects().isEmpty())
        return 1;
    return app.exec();
}

#include "main.moc"
