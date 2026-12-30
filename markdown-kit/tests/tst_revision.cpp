#include <QtTest>
#include "AnnotationModel.h"
#include "MarkdownDocument.h"
#include "MarkdownRevision.h"
#include "MarkdownStream.h"

class RevisionTest : public QObject
{
    Q_OBJECT
private slots:
    void independentDecisions()
    {
        MarkdownDocument doc;
        MarkdownRevision r;
        r.setDocument(&doc);
        doc.resetContent("a","a x b\n\nold\n\nlast");
        QVERIFY(r.compare(0,doc.markdown().size(),"long x c\n\nNEW\n\nEND"));
        QCOMPARE(r.changes().size(),4);
        const auto first=r.changes().first().toMap()["id"].toString();
        QVERIFY(r.acceptChange(first));
        const int version=doc.revision();
        QVERIFY(r.acceptChange(first));
        QCOMPARE(doc.revision(),version);
        QCOMPARE(r.changes().first().toMap()["start"].toInt(),7);
        QVERIFY(r.rejectChange(r.changes().first().toMap()["id"].toString()));
        QVERIFY(!r.replaceOriginal());
        QVERIFY(r.acceptAll());
        QCOMPARE(doc.markdown(),"long x b\n\nNEW\n\nEND");
        QCOMPARE(r.history().size(),4);
        QVERIFY(doc.undo());
        QCOMPARE(doc.markdown(),"long x b\n\nold\n\nlast");
        QVERIFY(doc.undo());
        QCOMPARE(doc.markdown(),"a x b\n\nold\n\nlast");
    }

    void structureAndFormatting()
    {
        MarkdownDocument doc;
        doc.setRules({QVariantMap{{"name","scene"},{"marker","%%"}}});
        MarkdownRevision r;
        r.setDocument(&doc);
        QString original="%% A\nfirst\n%% B\nsecond";
        doc.resetContent("a",original);
        const auto id=doc.nodesByType("scene").last().toMap()["id"];
        const QString target="%% B\nsecond\n%% A\nfirst";
        QVERIFY(r.compare(0,original.size(),target));
        QCOMPARE(r.changes().first().toMap()["action"].toString(),"move");
        QVERIFY(r.acceptAll());
        QCOMPARE(doc.markdown(),target);
        QCOMPARE(doc.nodesByType("scene").first().toMap()["id"],id);
        QVERIFY(doc.undo());
        QCOMPARE(doc.markdown(),original);
        QVERIFY(r.compare(0,0,"%% Intro\nstart\n"));
        QCOMPARE(r.changes().first().toMap()["kind"].toString(),"section");
        QVERIFY(r.acceptAll());
        QVERIFY(r.compare(0,doc.markdown().size(),original));
        QCOMPARE(r.changes().first().toMap()["action"].toString(),"delete");
        QVERIFY(r.acceptAll());
        QCOMPARE(doc.markdown(),original);
        doc.resetContent("format","A\r\n```\r\nx\r\n```\r\ne\u0301!");
        const QString formatted="**A**\r\n```\r\ny\r\n```\r\ne\u0300!";
        QVERIFY(r.compare(0,doc.markdown().size(),formatted));
        QCOMPARE(r.changes().size(),3);
        QCOMPARE(r.changes()[1].toMap()["kind"].toString(),"code");
        QCOMPARE(r.changes().last().toMap()["before"].toString(),QStringLiteral("e\u0301"));
        QVERIFY(r.acceptAll());
        QCOMPARE(doc.markdown(),formatted);
    }

    void candidateGuards()
    {
        MarkdownDocument doc;
        MarkdownRevision r;
        r.setDocument(&doc);
        doc.resetContent("a","ab\r\ncd");
        const auto t=r.beginCandidate(1,1,"insert");
        QVERIFY(r.append(t,"!"));
        QVERIFY(r.finish(t));
        QCOMPARE(doc.markdown(),"ab\r\ncd");
        QVERIFY(r.acceptAll());
        QCOMPARE(doc.markdown(),"a!b\r\ncd");
        const auto t2=r.beginCandidate(0,2,"scene");
        QVERIFY(!r.append(t,"late"));
        QVERIFY(r.append(t2,"plan"));
        QVERIFY(r.finish(t2));
        QVERIFY(r.insertBelow());
        QCOMPARE(doc.markdown(),"a!b\r\n\r\nplan\r\ncd");
        const auto old=r.begin(0,2);
        QVERIFY(doc.replace(0,0,"!"));
        QVERIFY(!r.append(old,"late"));
        QVERIFY(!r.finish(old));
        QVERIFY(r.stale());
        const auto next=r.begin(0,1);
        doc.resetContent("b","other");
        QVERIFY(!r.finish(next));
        QVERIFY(!r.running());
        QVERIFY(r.history().isEmpty());
        QVERIFY(r.compare(0,5,"new"));
        QVERIFY(r.replaceOriginal());
        QCOMPARE(doc.markdown(),"new");
        QVERIFY(doc.undo());
        QCOMPARE(doc.markdown(),"other");
    }

    void pendingAndFinal()
    {
        MarkdownStream s;
        s.setRules({QVariantMap{{"name","scene"},{"marker","%%"}},
                    QVariantMap{{"name","box"},{"kind","container"},{"marker",":::"}}});
        const QString t=s.begin();
        QSignalSpy ready(&s,&MarkdownStream::regionReady);
        QString all;
        auto feed=[&](QString chunk) {
            all+=chunk;
            QVERIFY(s.append(t,chunk));
            QVERIFY(QMetaObject::invokeMethod(&s,"flushPending"));
        };
        feed("intro\r");
        QCOMPARE(s.markdown(),"intro");
        feed("\n\n**bold");
        QCOMPARE(s.pendingText(),"**bold");
        feed("** *it");
        feed("* [link](");
        QCOMPARE(ready.size(),1);
        feed("url)\n\n```\n\n%% code\n\n");
        QVERIFY(s.pendingText().startsWith("```"));
        feed("```\n\n::: open\n\n");
        QVERIFY(s.pendingText().startsWith(":::"));
        feed(":::\n\n|a|b|\n|---");
        QVERIFY(s.pendingText().startsWith("|a"));
        feed("|---|\n\n%");
        QCOMPARE(s.pendingText(),"%");
        feed("% Scene\n");
        feed(QString(QChar(0xd83d)));
        QVERIFY(!s.markdown().back().isHighSurrogate());
        feed(QString(QChar(0xde03)));
        QVERIFY(s.finish(t));
        QCOMPARE(s.markdown(),all);
        QVERIFY(s.pendingText().isEmpty());
        MarkdownDocument doc;
        doc.setRules(s.rules());
        doc.resetContent("a",all);
        QCOMPARE(s.nodes().size(),doc.nodes().size());
        for (int i=0;i<s.nodes().size();++i)
            for (auto key : {"type","kind","start","end","title","contentStart","contentEnd"})
                QCOMPARE(s.nodes()[i].toMap()[key],doc.nodes()[i].toMap()[key]);
        const auto token=s.begin();
        QVERIFY(s.append(token,"part\n\npart"));
        QTRY_COMPARE(s.stableLength(),6);
        QVERIFY(s.cancel(token));
        QVERIFY(s.markdown().isEmpty());
        QVERIFY(!s.finish(token));
    }

    void performanceProbe()
    {
        for (int length : {5000,100000}) {
            MarkdownDocument doc;
            doc.setRules({QVariantMap{{"name","scene"},{"marker","%%"}}});
            const QString row=QString(98,QChar(0x6587))+"\n\n";
            const QString input=row.repeated(length/100);
            QElapsedTimer timer;
            timer.start();
            doc.resetContent("perf",input);
            const double load=timer.nsecsElapsed()/1.e6;
            QList<double> times;
            for (int i=0;i<21;++i) {
                timer.restart();
                QVERIFY(doc.replace(length/2+1,length/2+1,"a"));
                if (i) times.append(timer.nsecsElapsed()/1.e6);
            }
            std::sort(times.begin(),times.end());
            qInfo() << "model" << length << "load_ms" << load << "p95_ms" << times[18];
            if (length==5000) {
                doc.resetContent("perf",input);
                AnnotationModel notes;
                notes.setDocument(&doc);
                for (int i=0;i<1000;++i) {
                    const int p=(i/20)*100+i%20;
                    QVERIFY(!notes.add(p,p+1,"test").isEmpty());
                }
                timer.restart();
                QVERIFY(doc.replace(0,0,"x"));
                qInfo() << "anchors_1000_ms" << timer.nsecsElapsed()/1.e6;
                QCOMPARE(notes.threads().size(),1000);
            }
        }
    }
    void streamBatchesAndRejectsLateTokens()
    {
        MarkdownStream stream;
        QSignalSpy changed(&stream, &MarkdownStream::markdownChanged);
        const QString first = stream.begin();
        QVERIFY(!first.isEmpty());
        QVERIFY(stream.running());
        QVERIFY(stream.append(first, QStringLiteral("# ") + QChar(0x6807)));
        QVERIFY(stream.append(first, QStringLiteral("\n") + QChar(0x6B63) + QChar(0x6587)));
        QVERIFY(stream.finish(first));
        QCOMPARE(stream.markdown(), QStringLiteral("# ") + QChar(0x6807) + QStringLiteral("\n") + QChar(0x6B63) + QChar(0x6587));
        QVERIFY(!stream.running());
        QVERIFY(!stream.append(first, QStringLiteral("late")));
        QVERIFY(!stream.finish(first));
        QVERIFY(changed.count() <= 3);
        const QString cancelled = stream.begin();
        QVERIFY(stream.append(cancelled, QStringLiteral("discard")));
        QVERIFY(stream.cancel(cancelled));
        QVERIFY(!stream.append(cancelled, QStringLiteral("late")));
        QCOMPARE(stream.markdown(), QString());
    }
    void compareBuildsChangeAndAcceptsTransaction()
    {
        const QString original = QString(QChar(0x7532)) + QChar(0x4E59) + QChar(0x4E19);
        const QString proposed = QString(QChar(0x7532)) + QChar(0x4E01) + QChar(0x4E19);
        MarkdownDocument document;
        document.resetContent(QStringLiteral("doc"), original);
        MarkdownRevision revision;
        revision.setDocument(&document);
        QVERIFY(revision.compare(0, original.size(), proposed));
        QCOMPARE(revision.changes().size(), 1);
        const QVariantMap change = revision.changes().first().toMap();
        QCOMPARE(change.value(QStringLiteral("before")).toString(), QString(QChar(0x4E59)));
        QCOMPARE(change.value(QStringLiteral("after")).toString(), QString(QChar(0x4E01)));
        QVERIFY(change.contains(QStringLiteral("inlineSpans")));
        QVERIFY(revision.acceptChange(change.value(QStringLiteral("id")).toString()));
        QCOMPARE(document.markdown(), proposed);
        QVERIFY(revision.changes().isEmpty());
        QVERIFY(document.undo());
        QCOMPARE(document.markdown(), original);
    }
    void streamRevisionAndStaleProtection()
    {
        const QString original = QString(QChar(0x539F)) + QChar(0x6587) + QChar(0x5728) + QChar(0x6B64);
        MarkdownDocument document;
        document.resetContent(QStringLiteral("doc"), original);
        MarkdownRevision revision;
        revision.setDocument(&document);
        const QString token = revision.begin(0, original.size());
        QVERIFY(revision.append(token, QString(QChar(0x5019))));
        QVERIFY(revision.append(token, QString(QChar(0x9009)) + QChar(0x6587) + QChar(0x672C)));
        QVERIFY(revision.finish(token));
        QVERIFY(!revision.running());
        QVERIFY(!revision.changes().isEmpty());
        const QVariantMap change = revision.changes().first().toMap();
        QVERIFY(document.replace(0, 0, QString(QChar(0x65B0))));
        QVERIFY(revision.stale());
        QVERIFY(!revision.acceptChange(change.value(QStringLiteral("id")).toString()));
        QCOMPARE(document.markdown().front(), QChar(0x65B0));
    }
    void rejectAndAcceptAll()
    {
        MarkdownDocument document;
        document.resetContent(QStringLiteral("doc"), QStringLiteral("one two three"));
        MarkdownRevision revision;
        revision.setDocument(&document);
        QVERIFY(revision.compare(4, 7, QStringLiteral("TWO")));
        QVERIFY(revision.rejectAll());
        QCOMPARE(document.markdown(), QStringLiteral("one two three"));
        QVERIFY(revision.compare(4, 7, QStringLiteral("TWO")));
        QVERIFY(revision.acceptAll());
        QCOMPARE(document.markdown(), QStringLiteral("one TWO three"));
    }
    void rejectsInvalidAndSurrogateSplitRanges()
    {
        const QString emoji = QString::fromUtf8("\xF0\x9F\x98\x80");
        MarkdownDocument document;
        document.resetContent(QStringLiteral("doc"), QStringLiteral("A") + emoji + QStringLiteral("B"));
        MarkdownRevision revision;
        revision.setDocument(&document);
        QVERIFY(revision.compare(0, document.markdown().size(), QStringLiteral("A") + QString::fromUtf8("\xF0\x9F\x98\x83") + QStringLiteral("B")));
        QVERIFY(!revision.compare(2, 3, QStringLiteral("x")));
        QVERIFY(revision.acceptChange(revision.changes().first().toMap()["id"].toString()));
        QCOMPARE(document.markdown(), QString::fromUtf8(u8"A\U0001F603B"));
        QVERIFY(!revision.compare(-1, 1, QStringLiteral("x")));
        QVERIFY(!revision.compare(0, document.markdown().size() + 1, QStringLiteral("x")));
    }
};
QTEST_GUILESS_MAIN(RevisionTest)
#include "tst_revision.moc"
