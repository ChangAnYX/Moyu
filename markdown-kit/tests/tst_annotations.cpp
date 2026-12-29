#include <QtTest>
#include "MarkdownDocument.h"
#include "AnnotationModel.h"

class AnnotationTest : public QObject
{
    Q_OBJECT
private slots:
    void timelineAndAnchorShift()
    {
        MarkdownDocument d; d.resetContent("doc", "hello world");
        AnnotationModel a; a.setDocument(&d);
        const QString id=a.add(6,11,"first","A"); QVERIFY(!id.isEmpty());
        QVERIFY(a.reply(id,"second","B"));
        QCOMPARE(a.threads().first().toMap().value("entries").toList().size(),2);
        QVERIFY(d.replace(0,0,"new "));
        QCOMPARE(a.threads().first().toMap().value("start").toInt(),10);
        QVERIFY(a.setMode(id,"timeline"));
        QVERIFY(a.resolve(id,true));
    }
    void orphanUndoAndConservativeRestore()
    {
        MarkdownDocument d; d.resetContent("doc", "alpha target omega");
        AnnotationModel a; a.setDocument(&d);
        const QString id=a.add(6,12,"note","A");
        QVERIFY(!id.isEmpty());
        QVERIFY(d.replace(6,12,"gone"));
        QVERIFY(a.threads().first().toMap().value("orphan").toBool());
        QVERIFY(d.undo());
        auto thread = a.threads().first().toMap();
        QVERIFY(!thread.value("orphan").toBool());
        QCOMPARE(thread.value("start").toInt(),6);
        QCOMPARE(thread.value("quote").toString(),QString("target"));
        const QVariantMap saved = a.snapshot();
        d.resetContent("doc", "target ... target");
        QVERIFY(a.restore(saved));
        QVERIFY(a.threads().first().toMap().value("orphan").toBool());
        d.resetContent("other", "target");
        QVERIFY(!a.restore(saved));
        QVERIFY(a.threads().first().toMap().value("orphan").toBool());
    }
    void moveAndReplyHistory()
    {
        MarkdownDocument d; d.resetContent("doc", "one\ntwo\nthree");
        AnnotationModel a; a.setDocument(&d);
        const QString id = a.add(4,7,"comment","A");
        QVERIFY(a.reply(id,"followup","B"));
        QVERIFY(d.replace(0,0,"prefix "));
        QCOMPARE(a.threads().first().toMap().value("start").toInt(),11);
        QVERIFY(a.setMode(id,"summary"));
        QVERIFY(!a.setMode(id,"invalid"));
        QCOMPARE(a.threads().first().toMap().value("entries").toList().size(),2);
    }
};
QTEST_GUILESS_MAIN(AnnotationTest)
#include "tst_annotations.moc"
