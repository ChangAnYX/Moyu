#include <QtTest>
#include <QQmlApplicationEngine>
#include <QQmlComponent>
#include <QQuickItem>
#include <QTemporaryDir>
#include "MarkdownDocument.h"
#include "AnnotationModel.h"
#include "MarkdownRevision.h"
#include "MarkdownStream.h"

class MarkdownQmlTest : public QObject
{
    Q_OBJECT
private slots:
    void editorQmlLoadsAndEdits()
    {
        QQmlEngine engine;
        QQmlComponent component(&engine);
        component.setData(R"QML(
            import QtQuick
            import MarkdownKit
            MarkdownEditor {
                width: 600; height: 400
                document.rules: [{name: "scene", marker: "%%", level: 1}]
                Component.onCompleted: document.resetContent("qml-test", "%% scene\nhello world")
            }
        )QML", QUrl(QStringLiteral("inline:editor.qml")));
        QScopedPointer<QObject> object(component.create());
        QVERIFY2(object, qPrintable(component.errorString()));
        auto *item = qobject_cast<QQuickItem *>(object.data());
        QVERIFY(item);
        auto *doc = qvariant_cast<MarkdownDocument *>(object->property("document"));
        QVERIFY(doc);
        QCOMPARE(doc->nodesByType(QStringLiteral("scene")).size(), 1);
        QVERIFY(doc->replace(8, 13, QStringLiteral("Qt")));
        QCOMPARE(doc->markdown(), QStringLiteral("%% scene\nhello Qt"));
    }
};
QTEST_MAIN(MarkdownQmlTest)
#include "tst_markdownqml.moc"
