#include <QtTest>
#include "MarkdownDocument.h"

class DocumentTest : public QObject
{
    Q_OBJECT
private slots:
    void replacementUndoRedo()
    {
        MarkdownDocument d;
        d.resetContent("a", "hello world");
        QVERIFY(d.replace(6, 11, "Qt"));
        QCOMPARE(d.markdown(), QString("hello Qt"));
        QVERIFY(d.undo()); QCOMPARE(d.markdown(), QString("hello world"));
        QVERIFY(d.redo()); QCOMPARE(d.markdown(), QString("hello Qt"));
    }
    void sectionNodesIgnoreFences()
    {
        MarkdownDocument d;
        d.setRules({QVariantMap{{"name","scene"},{"marker","%%"},{"level",1}}});
        d.resetContent("x", "%% First\na\n```\n%% Fake\n```\n%% Second\nb");
        const auto scenes=d.nodesByType("scene");
        QCOMPARE(scenes.size(), 2);
        QCOMPARE(scenes[0].toMap().value("title").toString(), QString("First"));
        QCOMPARE(scenes[1].toMap().value("title").toString(), QString("Second"));
    }
    void unicodeBoundary()
    {
        MarkdownDocument d; d.resetContent("x", QString::fromUtf8(u8"a😀中"));
        QCOMPARE(d.utf16ToUtf8(3), 5);
        QVERIFY(!d.replace(2, 3, "x"));
    }
    void projectionMapsSectionMarkers()
    {
        MarkdownDocument d;
        d.setRules({QVariantMap{{"name","scene"},{"marker","%%"},{"level",1}}});
        d.resetContent("x", "%% First\nalpha\n%% Second\nbeta");
        const QString source = d.markdown();
        const int alpha = source.indexOf("alpha");
        const int visualAlpha = d.sourceToVisual(alpha);
        QVERIFY(visualAlpha > 0);
        QVERIFY(visualAlpha < alpha);
        QCOMPARE(d.visualToSource(visualAlpha), alpha);
    }
};
QTEST_GUILESS_MAIN(DocumentTest)
#include "tst_document.moc"
