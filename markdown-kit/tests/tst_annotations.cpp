#include <QtTest>
#include "MarkdownDocument.h"
#include "AnnotationModel.h"

class AnnotationTest : public QObject
{
    Q_OBJECT
private slots:
    void removeEntriesById()
    {
        MarkdownDocument d; d.resetContent("doc","hello");
        AnnotationModel a; a.setDocument(&d);
        const auto id = a.add(0,5,"one");
        QVERIFY(d.replace(2,2,"!"));
        QVERIFY(a.reply(id,"two"));
        QVERIFY(a.resolve(id,true));
        auto thread = [&]{ return a.threads().first().toMap(); };
        const auto entries = thread()["entries"].toList();
        const auto first = entries[0].toMap()["id"].toString();
        const auto reply = entries[1].toMap()["id"].toString();
        const auto resolution = entries[2].toMap()["id"].toString();
        QVERIFY(a.restore(a.snapshot()));
        QVERIFY(a.removeEntry(id,reply));
        QVERIFY(!a.removeEntry(id,reply));
        QVERIFY(thread()["resolved"].toBool());
        QVERIFY(a.removeEntry(id,resolution));
        QVERIFY(!thread()["resolved"].toBool());
        QCOMPARE(thread()["entries"].toList().first().toMap()["quote"].toString(),"hello");
        QCOMPARE(thread()["currentQuote"].toString(),"he!llo");
        QVERIFY(a.removeEntry(id,first));
        QVERIFY(a.threads().isEmpty());
        QCOMPARE(d.markdown(),"he!llo");
        QVERIFY(d.undo());
        QVERIFY(a.threads().isEmpty());
    }

    void legacyEntryIds()
    {
        MarkdownDocument d; d.resetContent("doc","word");
        AnnotationModel a; a.setDocument(&d);
        const auto id = a.add(0,4,"one");
        auto saved = a.snapshot();
        auto t = a.threads().first().toMap();
        auto entry = t["entries"].toList().first().toMap();
        entry.remove("id");
        t["entries"] = QVariantList{entry,entry};
        saved["threads"] = QVariantList{t};
        QVERIFY(a.restore(saved));
        const auto restored = a.threads().first().toMap()["entries"].toList();
        const auto key = restored.first().toMap()["id"].toString();
        QVERIFY(!key.isEmpty());
        QVERIFY(key != restored.last().toMap()["id"].toString());
        t["entries"] = QVariantList{restored.first(),restored.first()};
        saved["threads"] = QVariantList{t};
        QVERIFY(!a.restore(saved));
        QVERIFY(a.removeEntry(id,key));
        QCOMPARE(a.threads().first().toMap()["entries"].toList().size(),1);
    }

    void anchorsFollowScene()
    {
        MarkdownDocument d;
        d.setRules({QVariantMap{{"name","scene"},{"marker","%%"}}});
        d.resetContent("doc","%% A\none\n%% B\ntwo");
        AnnotationModel a; a.setDocument(&d);
        const auto scenes = d.nodesByType("scene");
        const auto first = scenes.first().toMap()["id"].toString();
        const auto last = scenes.last().toMap()["id"].toString();
        QVERIFY(!a.add(14,17,"note").isEmpty());
        const auto node = a.threads().first().toMap()["nodeId"].toString();
        QVERIFY(!node.isEmpty());
        auto check = [&](int pos) {
            const auto t = a.threads().first().toMap();
            QVERIFY(!t["orphan"].toBool());
            QCOMPARE(t["nodeId"].toString(),node);
            QCOMPARE(d.nodeById(node)["parentId"].toString(),last);
            QCOMPARE(t["start"].toInt(),pos);
            QCOMPARE(t["currentQuote"].toString(),"two");
        };
        QVERIFY(d.moveNode(last,first,true));
        check(5);
        QVERIFY(d.undo());
        check(14);
        QVERIFY(d.redo());
        check(5);
    }

    void entryHistoryAndPartialUndo()
    {
        MarkdownDocument d; d.resetContent("doc","abc target xyz");
        AnnotationModel a; a.setDocument(&d);
        const auto id = a.add(4,10,"note","A","assistant");
        auto thread = [&] { return a.threads().first().toMap(); };
        QCOMPARE(thread()["baseRevision"].toInt(),d.revision());
        QCOMPARE(thread()["contextBefore"].toString(),"abc ");
        QCOMPARE(thread()["contextAfter"].toString()," xyz");
        QVERIFY(d.replace(7,7,"!"));
        QCOMPARE(thread()["currentQuote"].toString(),"tar!get");
        QVERIFY(a.reply(id,"reply","B"));
        QVERIFY(d.replace(2,6,""));
        QCOMPARE(thread()["currentQuote"].toString(),"r!get");
        QVERIFY(d.undo());
        QCOMPARE(thread()["currentQuote"].toString(),"tar!get");
        QVERIFY(a.resolve(id,true,"B"));
        QVERIFY(a.resolve(id,true,"B"));
        QVERIFY(a.resolve(id,false,"A"));
        QVERIFY(a.reanchor(id,0,3));
        QCOMPARE(thread()["quote"].toString(),"target");
        QCOMPARE(thread()["currentQuote"].toString(),"abc");
        const auto entries = thread()["entries"].toList();
        QCOMPARE(entries.size(),5);
        QCOMPARE(entries[0].toMap()["authorType"].toString(),"assistant");
        QCOMPARE(entries[1].toMap()["quote"].toString(),"tar!get");
        QCOMPARE(entries[2].toMap()["kind"].toString(),"resolution");
        QCOMPARE(entries[3].toMap()["kind"].toString(),"reopen");
        QCOMPARE(entries[4].toMap()["kind"].toString(),"system");
        QVERIFY(entries[4].toMap()["time"].toString().endsWith("Z"));
    }

    void duplicateQuotesAndIsolation()
    {
        MarkdownDocument d; d.resetContent("doc","word word");
        AnnotationModel a; a.setDocument(&d);
        const auto id = a.add(5,9,"note");
        const auto saved = a.snapshot();
        d.resetContent("doc","word word");
        QVERIFY(a.restore(saved));
        QVERIFY(!a.threads().first().toMap()["orphan"].toBool());
        QCOMPARE(a.threads().first().toMap()["start"].toInt(),5);
        d.resetContent("doc","word word!");
        QVERIFY(a.restore(saved));
        QVERIFY(a.threads().first().toMap()["orphan"].toBool());
        d.resetContent("doc","word");
        QVERIFY(a.threads().first().toMap()["orphan"].toBool());
        QVERIFY(a.reanchor(id,0,4));
        auto invalid = saved;
        const auto t = a.threads().first().toMap();
        invalid["threads"] = QVariantList{t,t};
        QVERIFY(!a.restore(invalid));
        QCOMPARE(a.threads().size(),1);
        d.resetContent("other","word");
        QVERIFY(!a.reanchor(id,0,4));
        QVERIFY(!a.reply(id,"new"));
        QVERIFY(a.snapshot()["threads"].toList().isEmpty());
    }

    void paragraphAndGraphemes()
    {
        MarkdownDocument d; d.resetContent("doc",QString::fromUtf8(u8"# Title\n\ne\u0301😀"));
        AnnotationModel a; a.setDocument(&d);
        QVERIFY(!a.add(3,3,"note").isEmpty());
        QCOMPARE(a.threads().first().toMap()["quote"].toString(),"Title");
        QVERIFY(a.add(8,8,"blank").isEmpty());
        QVERIFY(a.add(9,10,"combining").isEmpty());
        QVERIFY(a.add(11,12,"surrogate").isEmpty());
        QVERIFY(!a.add(9,13,"whole").isEmpty());
    }

    void restoreAllDeletedAnchors()
    {
        MarkdownDocument d; d.resetContent("doc","a bc de");
        AnnotationModel a; a.setDocument(&d);
        const QString id = a.add(2,4,"one");
        a.add(5,7,"two");
        QVERIFY(d.replace(2,7,""));
        QVERIFY(a.reply(id,"reply"));
        QVERIFY(d.undo());
        const auto threads = a.threads();
        QCOMPARE(threads[0].toMap()["start"].toInt(),2);
        QCOMPARE(threads[0].toMap()["entries"].toList().size(),2);
        QCOMPARE(threads[1].toMap()["start"].toInt(),5);
        for (const auto &v : threads) QVERIFY(!v.toMap()["orphan"].toBool());
    }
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
        QCOMPARE(a.threads().first().toMap()["mode"].toString(),"summary");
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
