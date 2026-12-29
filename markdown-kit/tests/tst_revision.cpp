#include <QtTest>
#include "MarkdownDocument.h"
#include "MarkdownRevision.h"
#include "MarkdownStream.h"

class RevisionTest : public QObject
{
    Q_OBJECT
private slots:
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
        QVERIFY(!revision.compare(-1, 1, QStringLiteral("x")));
        QVERIFY(!revision.compare(0, document.markdown().size() + 1, QStringLiteral("x")));
    }
};
QTEST_GUILESS_MAIN(RevisionTest)
#include "tst_revision.moc"
