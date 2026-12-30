#include <QtTest>
#include "MarkdownDocument.h"

class DocumentTest : public QObject
{
    Q_OBJECT
private slots:
    void disabledRulesAndParagraphIdentity()
    {
        MarkdownDocument d;
        d.setRules({QVariantMap{{"name","scene"},{"marker","%%"},{"enabled",false}}});
        d.resetContent("doc","%% title\nbody");
        QVERIFY(d.nodesByType("scene").isEmpty());
        QCOMPARE(d.displayText(),d.markdown());
        const auto id = d.nodeAt(9)["id"].toString();
        QVERIFY(d.replace(9,9,"new "));
        QCOMPARE(d.nodeAt(10)["id"].toString(),id);
        d.setRules({QVariantMap{{"name","scene"},{"marker","%%"}}});
        QCOMPARE(d.nodesByType("scene").size(),1);
        QCOMPARE(d.markdown(),"%% title\nnew body");
    }

    void customClosingOutsideCode()
    {
        MarkdownDocument d;
        d.setRules({QVariantMap{{"name","mark"},{"marker","=="},{"kind","inline"}}});
        d.resetContent("doc","==text `==` end==\n==unclosed `==`");
        const auto marks = d.nodesByType("mark");
        QCOMPARE(marks.size(),1);
        QCOMPARE(marks.first().toMap()["title"].toString(),"text `==` end");
    }

    void ruleTreeAndContexts()
    {
        MarkdownDocument d;
        d.setRules({QVariantMap{{"name","scene"},{"marker","%%"}},
                    QVariantMap{{"name","beat"},{"marker","%>"},{"level",2}},
                    QVariantMap{{"name","mark"},{"marker","=="},{"kind","inline"}},
                    QVariantMap{{"name","ref"},{"marker","[["},{"closing","]]"},{"kind","ReferenceRule"}},
                    QVariantMap{{"name","box"},{"marker",":::"},{"kind","container"}},
                    QVariantMap{{"name","label"},{"marker","@@"},{"kind","line"}},
                    QVariantMap{{"name","divider"},{"marker","@@"},{"kind","separator"},{"priority",5}}});
        d.resetContent("doc","# Heading\n%% One\ntext ==yes== `==no==` [[hero]]\n%> Beat\n::: box\n@@ divider\n:::\n\\==no==\n```\n%% no\n```\n%% Two");
        const auto scene = d.nodesByType("scene").first().toMap();
        const auto beat = d.nodesByType("beat").first().toMap();
        QCOMPARE(d.nodesByType("heading").size(),1);
        QCOMPARE(d.nodesByType("scene").size(),2);
        QCOMPARE(d.nodesByType("mark").size(),1);
        QCOMPARE(d.nodesByType("label").size(),0);
        QCOMPARE(d.nodesByType("ref").first().toMap()["attributes"].toMap()["target"].toString(),"hero");
        QCOMPARE(beat["parentId"],scene["id"]);
        QVERIFY(scene["children"].toStringList().contains(beat["id"].toString()));
        const auto box = d.nodesByType("box").first().toMap();
        QCOMPARE(box["parentId"],beat["id"]);
        QCOMPARE(d.nodesByType("divider").first().toMap()["parentId"],box["id"]);
        QVERIFY(d.replaceNodeContent(box["id"].toString(),"new"));
        QVERIFY(d.markdown().contains("::: box\nnew\n:::"));
    }
    void stableIdentityAndMoveWithoutFinalNewline()
    {
        MarkdownDocument d;
        d.setRules({QVariantMap{{"name","scene"},{"marker","%%"}}});
        d.resetContent("doc","%% A\none\n%% A\ntwo");
        const auto scenes = d.nodesByType("scene");
        const auto id = scenes.last().toMap()["id"].toString();
        QVERIFY(d.replace(0,0,"%% A\nzero\n"));
        QCOMPARE(d.nodeById(id)["ordinal"].toInt(),3);
        const int title = d.nodeById(id)["start"].toInt()+3;
        QVERIFY(d.replace(title,title+1,"B"));
        QCOMPARE(d.nodeById(id)["title"].toString(),"B");
        const auto snapshot = d.structureSnapshot();
        const auto original = d.markdown();
        QVERIFY(d.moveNode(id,scenes.first().toMap()["id"].toString(),true));
        QCOMPARE(d.markdown(),"%% A\nzero\n%% B\ntwo\n%% A\none");
        QCOMPARE(d.nodeById(id)["ordinal"].toInt(),2);
        QVERIFY(!d.restoreStructure(snapshot));
        QVERIFY(d.undo());
        QCOMPARE(d.markdown(),original);
        QCOMPARE(d.nodeById(id)["ordinal"].toInt(),3);
        QVERIFY(d.redo());
        QCOMPARE(d.nodeById(id)["ordinal"].toInt(),2);
        d.resetContent("doc",original);
        QVERIFY(d.restoreStructure(snapshot));
        QCOMPARE(d.nodeById(id)["ordinal"].toInt(),3);
    }
    void nestedInlineAndFences()
    {
        MarkdownDocument d;
        const QString source = "**bold *nested*** [~~strike~~](dest) `**literal**` \\*none\\*";
        d.resetContent("demo",source);
        QCOMPARE(d.displayText(),"bold nested strike **literal** \\*none\\*");
        QCOMPARE(d.formatRanges().size(),5);
        d.selectSource(8,8);
        QCOMPARE(d.displayText(),source);
        QCOMPARE(d.markdown(),source);
        QVERIFY(!d.canUndo());
        d.setRules({QVariantMap{{"name","scene"},{"marker","%%"}}});
        d.resetContent("demo","~~~~cpp\n~~~\n%% literal\n~~~~\n%% scene");
        QCOMPARE(d.nodesByType("scene").size(),1);
        QCOMPARE(d.projection().blocks.first().language,"cpp");
        QVERIFY(d.projection().blocks[2].code);
    }
    void batchBoundariesAndSearch()
    {
        MarkdownDocument d;
        const QString text = QString::fromUtf8(u8"one e\u0301 **one** 😀");
        d.resetContent("demo",text);
        QVERIFY(!d.transactMany({{0,4,"a"},{3,5,"b"}},{},{}));
        QVERIFY(!d.transactMany({{5,5,"a"},{7,9,"b"}},{},{}));
        QCOMPARE(d.markdown(),text);
        QVERIFY(!d.canUndo());
        QCOMPARE(d.setSearch("e"),2);
        QCOMPARE(d.setSearch("one"),2);
        QCOMPARE(d.findMatch(0,true),9);
        QCOMPARE(d.findMatch(10,false),0);
        const int rev = d.revision();
        QCOMPARE(d.replaceMatches(-1,"x",0,0),2);
        QCOMPARE(d.markdown(),QString(text).replace("one","x"));
        QCOMPARE(d.revision(),rev+1);
        QVERIFY(d.undo());
        QCOMPARE(d.markdown(),text);
        QVERIFY(!d.canUndo());
        QVERIFY(d.redo());
        QCOMPARE(d.setSearch("one"),0);
    }
    void activeSourceMapping()
    {
        MarkdownDocument d;
        const auto line = QString::fromUtf8(u8"- [ ] **中文** [文档](old)");
        const auto source = "# H\r\n" + line + "\r\n*end*";
        d.resetContent("demo",source);
        const int first = source.indexOf(line);
        const int address = source.indexOf("old");
        QSignalSpy selection(&d,&MarkdownDocument::selectionRequested);
        d.selectSource(address,address+3);
        QCOMPARE(selection.size(),1);
        QCOMPARE(d.displayText(),"H\n" + line + "\nend");
        for (int i=first; i<=first+line.size(); ++i)
            QCOMPARE(d.visualToSource(d.sourceToVisual(i)),i);
        QVERIFY(d.applyLiveEdit(d.sourceToVisual(address),d.sourceToVisual(address+3),"new"));
        QCOMPARE(d.markdown(), QString(source).replace("old","new"));
        QVERIFY(d.undo());
        QCOMPARE(d.markdown(),source);
        d.selectSource(2,2);
        QCOMPARE(d.displayText(),QString::fromUtf8(u8"# H\n\u2610 中文 文档\nend"));
        QVERIFY(d.canRedo());
        QVERIFY(d.redo());
        QCOMPARE(d.displayText(),"H\n" + QString(line).replace("old","new") + "\nend");
    }
    void projectionPreservesUneditedSlices()
    {
        MarkdownDocument d;
        const QString source = "## Same\nSame **Same**\n```md\n# **raw**\n```\n%? unknown";
        d.resetContent("demo", source);
        QCOMPARE(d.displayText(), "Same\nSame Same\n```md\n# **raw**\n```\n%? unknown");
        QVERIFY(d.applyLiveEdit(10,14,"new"));
        QCOMPARE(d.markdown(),"## Same\nSame **new**\n```md\n# **raw**\n```\n%? unknown");
        QVERIFY(d.undo());
        QCOMPARE(d.markdown(),source);
        QVERIFY(d.applyLiveEdit(10,14,{}));
        QVERIFY(d.markdown().startsWith("## Same\nSame \n"));
    }
    void crossFormatEdits()
    {
        MarkdownDocument d;
        d.resetContent("demo","**abcd**\n*efgh*");
        QVERIFY(d.applyLiveEdit(2,7,"!"));
        QCOMPARE(d.markdown(),"**ab**!*gh*");
        QVERIFY(d.undo());
        QCOMPARE(d.markdown(),"**abcd**\n*efgh*");
        QVERIFY(d.applyLiveEdit(2,2,"\n"));
        QCOMPARE(d.markdown(),"**ab**\n**cd**\n*efgh*");
    }
    void graphemesAndLinks()
    {
        MarkdownDocument d;
        d.resetContent("demo",QString::fromUtf8(u8"e\u0301 [label](test) `**x**`"));
        QVERIFY(!d.replace(1,1,"x"));
        QCOMPARE(d.displayText(),QString::fromUtf8(u8"e\u0301 label **x**"));
        QVERIFY(d.applyLiveEdit(3,8,"name"));
        QVERIFY(d.markdown().endsWith("[name](test) `**x**`"));
    }
    void moveUndoRedo()
    {
        MarkdownDocument d;
        d.setRules({QVariantMap{{"name","scene"},{"marker","%%"}}});
        d.resetContent("d","%% a\none\n%% b\ntwo\n");
        const auto scenes = d.nodesByType("scene");
        QVERIFY(d.moveNode(scenes[0].toMap()["id"].toString(),scenes[1].toMap()["id"].toString(),false));
        QCOMPARE(d.markdown(),"%% b\ntwo\n%% a\none\n");
        QVERIFY(d.undo());
        QCOMPARE(d.markdown(),"%% a\none\n%% b\ntwo\n");
        QVERIFY(d.redo());
        QCOMPARE(d.markdown(),"%% b\ntwo\n%% a\none\n");
    }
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

    void nativeMarkdownProjectionAndFormatRanges()
    {
        MarkdownDocument d;
        d.resetContent("x", "This is **bold** and *italic*.");
        const QString html = d.markdownToRichText(d.markdown());
        QVERIFY(html.contains("<b>") || html.contains("font-weight"));
        QVERIFY(html.contains("<i>") || html.contains("font-style"));
        const auto ranges = d.formatRanges();
        QVERIFY(!ranges.isEmpty());
        QCOMPARE(d.toMarkdown(), d.markdown());
    }
};
QTEST_GUILESS_MAIN(DocumentTest)
#include "tst_document.moc"
