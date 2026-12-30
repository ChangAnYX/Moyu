#include <QtTest>
#include <QQmlApplicationEngine>
#include <QQmlComponent>
#include <QQuickItem>
#include <QQuickWindow>
#include <QTextBlock>
#include <QTextDocument>
#include <QInputMethodEvent>
#include <QClipboard>
#include <QMimeData>
#include <QTemporaryDir>
#include "MarkdownDocument.h"
#include "AnnotationModel.h"
#include "MarkdownRevision.h"
#include "MarkdownStream.h"

class MarkdownQmlTest : public QObject
{
    Q_OBJECT
    static QQuickItem *visualChild(QQuickItem *parent, const QString &name)
    {
        if (parent->objectName() == name) return parent;
        for (auto *child : parent->childItems())
            if (auto *found = visualChild(child,name)) return found;
        return nullptr;
    }
private slots:
    void revisionAndStreamUi()
    {
        QQmlEngine engine;
        QQmlComponent component(&engine);
        component.setData("import QtQuick\nimport MarkdownKit\nMarkdownEditor { width:600; height:500 }",
                          QUrl("qrc:/revision.qml"));
        QTRY_VERIFY(!component.isLoading());
        QScopedPointer<QObject> object(component.create());
        QVERIFY2(object,qPrintable(component.errorString()));
        QQuickWindow window;
        window.resize(600,500);
        auto *editor=qobject_cast<QQuickItem *>(object.data());
        editor->setParentItem(window.contentItem());
        window.show();
        auto *doc=editor->property("document").value<MarkdownDocument *>();
        auto *r=editor->property("revision").value<MarkdownRevision *>();
        QVERIFY(doc && r);
        doc->resetContent("a","ab\ncd");
        auto *surface=visualChild(editor,"markdownSurface");
        QVERIFY(surface);
        QTRY_VERIFY(surface->property("contentHeight").toReal()>0);
        QTest::qWait(50);
        const auto initial=surface->property("contentHeight").toReal();
        const auto token=r->begin(0,2);
        QVERIFY(r->append(token,"xy"));
        QTRY_VERIFY(surface->property("contentHeight").toReal()>initial);
        QVERIFY(r->finish(token));
        const QString id=r->changes().first().toMap()["id"].toString();
        auto *card=visualChild(editor,"revision:"+id);
        auto *accept=visualChild(editor,"accept:"+id);
        QVERIFY(card && accept);
        QTRY_VERIFY(surface->property("contentHeight").toReal()>=initial+card->height());
        QVERIFY(card->y()>0);
        QTest::mouseClick(&window,Qt::LeftButton,Qt::NoModifier,
                          accept->mapToScene(accept->boundingRect().center()).toPoint());
        QTRY_COMPARE(doc->markdown(),"xy\ncd");
        QTRY_VERIFY(surface->property("contentHeight").toReal()<=initial+1);
        QVERIFY(doc->undo());
        QCOMPARE(doc->markdown(),"ab\ncd");

        QQmlComponent view(&engine);
        view.setData("import QtQuick\nimport MarkdownKit\nStreamingMarkdownView {width:400;height:250}",
                     QUrl("qrc:/reading.qml"));
        QTRY_VERIFY(!view.isLoading());
        QScopedPointer<QObject> preview(view.create());
        QVERIFY2(preview,qPrintable(view.errorString()));
        auto *stream=preview->property("stream").value<MarkdownStream *>();
        auto *tail=visualChild(qobject_cast<QQuickItem *>(preview.data()),"streamTail");
        QVERIFY(stream && tail);
        const auto t=stream->begin();
        QVERIFY(stream->append(t,"# Title\n\n**text"));
        QTRY_VERIFY(tail->property("text").toString().startsWith("**text"));
        QVERIFY(stream->append(t,"**"));
        QVERIFY(stream->finish(t));
        QCOMPARE(tail->property("text").toString(),"# Title\n\n**text**");
    }

    void editorTiming()
    {
        QQmlEngine engine;
        QQmlComponent component(&engine);
        component.setData("import QtQuick\nimport MarkdownKit\nMarkdownEditor { width:800; height:600 }",
                          QUrl("qrc:/timing.qml"));
        QTRY_VERIFY(!component.isLoading());
        QQuickWindow window;
        window.resize(800,600);
        QScopedPointer<QObject> object(component.create());
        QVERIFY2(object,qPrintable(component.errorString()));
        auto *editor=qobject_cast<QQuickItem *>(object.data());
        editor->setParentItem(window.contentItem());
        auto *doc=editor->property("document").value<MarkdownDocument *>();
        doc->setRules({QVariantMap{{"name","scene"},{"marker","%%"}}});
        window.show();
        QTest::qWait(50);
        for (int size : {5000,100000}) {
            const auto input=(QString(98,QChar(0x6587))+"\n\n").repeated(size/100);
            QElapsedTimer timer;
            timer.start();
            doc->resetContent("perf",input);
            QCoreApplication::processEvents();
            const auto load=timer.nsecsElapsed()/1.e6;
            QList<double> times;
            for (int i=0;i<21;++i) {
                timer.restart();
                QVERIFY(doc->replace(size/2+1,size/2+1,"a"));
                QCoreApplication::processEvents();
                if (i) times.append(timer.nsecsElapsed()/1.e6);
            }
            std::sort(times.begin(),times.end());
            qInfo() << "editor" << size << "load_ms" << load << "p95_ms" << times[18];
        }
    }

    void playgroundLoads()
    {
        const auto file = QFINDTESTDATA("../examples/Main.qml");
        QVERIFY(!file.isEmpty());
        QQmlEngine engine;
        QQmlComponent component(&engine,QUrl::fromLocalFile(file));
        QTRY_VERIFY(!component.isLoading());
        QScopedPointer<QObject> object(component.create());
        QVERIFY2(object,qPrintable(component.errorString()));
        auto *window = qobject_cast<QQuickWindow *>(object.data());
        QVERIFY(window && visualChild(window->contentItem(),"markdownSurface"));
        auto *editor = visualChild(window->contentItem(),"demoEditor");
        auto *nav = visualChild(window->contentItem(),"sceneNavigation");
        QVERIFY(editor && nav);
        auto *doc = editor->property("document").value<MarkdownDocument *>();
        QVERIFY(doc);
        QTRY_COMPARE(nav->property("count").toInt(),3);
        QVERIFY(doc->replace(0,0,"%% Intro\n"));
        QTRY_COMPARE(nav->property("count").toInt(),4);
        const auto intro = doc->nodesByType("scene").first().toMap();
        QVariant result;
        QVERIFY(QMetaObject::invokeMethod(editor,"selectNode",Q_RETURN_ARG(QVariant,result),
                                          Q_ARG(QVariant,intro.value("id"))));
        QVERIFY(result.toBool());
        QCOMPARE(editor->property("selectionStart").toInt(),0);
        QCOMPARE(editor->property("selectionEnd").toInt(),intro["end"].toInt());
        window->close();
    }

    void p0Editing_data()
    {
        QTest::addColumn<QString>("action");
        for (const char *name : {"lists","fences","tables","search","images","ime","selection"})
            QTest::newRow(name) << QString(name);
    }

    void p0Editing()
    {
        QFETCH(QString,action);
        QQmlEngine engine;
        QQmlComponent component(&engine);
        component.setData("import QtQuick\nimport MarkdownKit\nMarkdownEditor {width: 600; height: 400}",
                          QUrl("qrc:/p0.qml"));
        QTRY_VERIFY(!component.isLoading());
        QQuickWindow window;
        window.resize(600,400);
        QScopedPointer<QObject> object(component.create());
        QVERIFY2(object,qPrintable(component.errorString()));
        auto *item = qobject_cast<QQuickItem *>(object.data());
        item->setParentItem(window.contentItem());
        auto *surface = visualChild(item,"markdownSurface");
        auto *doc = item->property("document").value<MarkdownDocument *>();
        auto *notes = item->property("annotations").value<AnnotationModel *>();
        QVERIFY(surface && doc && notes);
        auto *text = surface->property("textDocument").value<QQuickTextDocument *>()->textDocument();
        window.show();
        surface->forceActiveFocus();
        QTRY_VERIFY(surface->hasActiveFocus());
        const auto ctrl = Qt::ControlModifier;
        const auto both = ctrl | Qt::ShiftModifier;
        auto key = [&](Qt::Key k, Qt::KeyboardModifiers mods = {}) { QTest::keyClick(&window,k,mods); };
        if (action == "lists") {
            doc->resetContent("demo","- [x] task");
            key(Qt::Key_End);
            key(Qt::Key_Tab);
            QCOMPARE(doc->markdown(),"  - [x] task");
            key(Qt::Key_Return);
            QCOMPARE(doc->markdown(),"  - [x] task\n  - [ ] ");
            key(Qt::Key_Backtab,Qt::ShiftModifier);
            QCOMPARE(doc->markdown(),"  - [x] task\n- [ ] ");
            doc->resetContent("demo","3. first\r\n4. second\r\n5. last");
            key(Qt::Key_End);
            key(Qt::Key_Return);
            QCOMPARE(doc->markdown(),"3. first\r\n4. \r\n5. second\r\n6. last");
            key(Qt::Key_Z,ctrl);
            QCOMPARE(doc->markdown(),"3. first\r\n4. second\r\n5. last");
        } else if (action == "fences") {
            doc->resetContent("demo","```cpp");
            key(Qt::Key_End);
            key(Qt::Key_Return);
            QCOMPARE(doc->markdown(),"```cpp\n\n```");
            QTest::keyClick(&window,'a');
            QCOMPARE(doc->markdown(),"```cpp\na\n```");
            doc->selectSource(6,6);
            key(Qt::Key_Return);
            QCOMPARE(doc->markdown(),"```cpp\n\na\n```");
            QVERIFY(text->firstBlock().next().blockFormat().background().style() != Qt::NoBrush);
        } else if (action == "tables") {
            const QString table = "| A | B |\n| --- | --- |\n| one | two |";
            doc->resetContent("demo",table);
            doc->selectSource(table.indexOf("one"),table.indexOf("one"));
            key(Qt::Key_Backtab,Qt::ShiftModifier);
            QCOMPARE(surface->property("selectedText").toString(),"B");
            doc->selectSource(2,2);
            key(Qt::Key_Insert,both);
            QCOMPARE(doc->markdown(),"| A |  | B |\n| --- | --- | --- |\n| one |  | two |");
            key(Qt::Key_Delete,both);
            QCOMPARE(doc->markdown(),table);
            key(Qt::Key_Return,both);
            QCOMPARE(doc->markdown(),"| A | B |\n| --- | --- |\n|  |  |\n| one | two |");
            key(Qt::Key_Backspace,both);
            QCOMPARE(doc->markdown(),table);
            key(Qt::Key_Z,ctrl);
            QVERIFY(doc->markdown().contains("|  |  |"));
            key(Qt::Key_Y,ctrl);
            QCOMPARE(doc->markdown(),table);
            doc->selectSource(1,1);
            key(Qt::Key_Backspace,both);
            QCOMPARE(doc->markdown(),table);
        } else if (action == "search") {
            doc->resetContent("demo","**one** keep one");
            const auto id = notes->add(8,12,"keep");
            key(Qt::Key_H,ctrl);
            auto *query = visualChild(item,"markdownQuery");
            auto *replacement = visualChild(item,"markdownReplacement");
            auto *button = visualChild(item,"markdownReplaceAll");
            QVERIFY(query && button && replacement);
            QTRY_VERIFY(query->hasActiveFocus() && button->isVisible());
            query->setProperty("text","one");
            key(Qt::Key_Return);
            QCOMPARE(surface->property("selectedText").toString(),"one");
            key(Qt::Key_Return,Qt::ShiftModifier);
            QCOMPARE(item->property("selectionStart").toInt(),13);
            replacement->setProperty("text","x");
            QTest::mouseClick(&window,Qt::LeftButton,{},button->mapToScene(button->boundingRect().center()).toPoint());
            QCOMPARE(doc->markdown(),"**x** keep x");
            QCOMPARE(notes->threads().first().toMap()["start"].toInt(),6);
            QVERIFY(!notes->threads().first().toMap()["orphan"].toBool());
            key(Qt::Key_Escape);
            QTRY_VERIFY(surface->hasActiveFocus());
            key(Qt::Key_Z,ctrl);
            QCOMPARE(doc->markdown(),"**one** keep one");
            QCOMPARE(notes->threads().first().toMap()["start"].toInt(),8);
            key(Qt::Key_F,ctrl);
            QTRY_VERIFY(query->hasActiveFocus());
            query->setProperty("text","one");
            QVariant replaced;
            QVERIFY(QMetaObject::invokeMethod(item,"replaceNext",Q_RETURN_ARG(QVariant,replaced),
                    Q_ARG(QVariant,"one"),Q_ARG(QVariant,"test")));
            QCOMPARE(replaced.toInt(),1);
            QCOMPARE(doc->markdown(),"**one** keep test");
            QCOMPARE(surface->property("selectedText").toString(),"one");
        } else if (action == "images") {
            if (QGuiApplication::platformName() != "offscreen") QSKIP("Isolated clipboard only");
            QTemporaryDir dir(QDir::current().filePath("mk-image-XXXXXX"));
            QVERIFY2(dir.isValid(),qPrintable(dir.errorString()));
            QImage image(32,16,QImage::Format_RGB32);
            image.fill(Qt::red);
            const auto file = dir.filePath("sample (1).png");
            QVERIFY(image.save(file));
            auto *mime = new QMimeData;
            mime->setUrls({QUrl::fromLocalFile(file)});
            QGuiApplication::clipboard()->setMimeData(mime);
            key(Qt::Key_V,ctrl);
            QVERIFY(doc->markdown().startsWith("![](file:"));
            QVERIFY(QMetaObject::invokeMethod(item,"resizeImage",Q_ARG(QVariant,160)));
            QVERIFY(doc->markdown().endsWith("{width=160}"));
            item->forceActiveFocus();
            QTRY_COMPARE(doc->displayText(),QString(QChar::ObjectReplacementCharacter));
            QTextCursor c(text);
            c.setPosition(1);
            QCOMPARE(c.charFormat().toImageFormat().width(),160);
            QCOMPARE(c.charFormat().toImageFormat().height(),80);
            surface->forceActiveFocus();
            QTRY_COMPARE(doc->displayText(),doc->markdown());
            QSignalSpy signal(item,SIGNAL(imagePasteRequested(QVariant)));
            QGuiApplication::clipboard()->setImage(image);
            key(Qt::Key_V,ctrl);
            QCOMPARE(signal.size(),1);
        } else if (action == "ime") {
            doc->resetContent("demo","**start**");
            doc->selectSource(7,7);
            QInputMethodEvent preedit("zhong",{});
            QCoreApplication::sendEvent(surface,&preedit);
            QInputMethodEvent cancel;
            QCoreApplication::sendEvent(surface,&cancel);
            QCOMPARE(doc->markdown(),"**start**");
            QVERIFY(!doc->canUndo());
            for (const auto ch : QString::fromUtf8(u8"中文，")) {
                QInputMethodEvent composition("pin",{});
                QCoreApplication::sendEvent(surface,&composition);
                QInputMethodEvent commit;
                commit.setCommitString(QString(ch));
                QCoreApplication::sendEvent(surface,&commit);
                QCoreApplication::processEvents();
            }
            QCOMPARE(doc->markdown(),QString::fromUtf8(u8"**start中文，**"));
            QCOMPARE(text->toPlainText(),doc->displayText());
        } else {
            doc->resetContent("demo","word\n**next**");
            doc->selectSource(4,0);
            key(Qt::Key_B,ctrl);
            QCOMPARE(doc->markdown(),"**word**\n**next**");
            QCOMPARE(surface->property("cursorPosition").toInt(),2);
            QCOMPARE(surface->property("selectedText").toString(),"word");
            key(Qt::Key_2,ctrl);
            QCOMPARE(doc->markdown(),"## **word**\n**next**");
            QCOMPARE(surface->property("cursorPosition").toInt(),5);
            key(Qt::Key_Z,ctrl);
            key(Qt::Key_Z,ctrl);
            QCOMPARE(doc->markdown(),"word\n**next**");
            QCOMPARE(surface->property("cursorPosition").toInt(),0);
        }
    }

    void annotationPlacement()
    {
        QQmlEngine engine;
        QQmlComponent component(&engine);
        component.setData("import QtQuick\nimport MarkdownKit\nMarkdownEditor {width: 550; height: 640}",QUrl("qrc:/notes.qml"));
        QTRY_VERIFY(!component.isLoading());
        QQuickWindow window;
        window.resize(550,640);
        QScopedPointer<QObject> object(component.create());
        QVERIFY2(object,qPrintable(component.errorString()));
        auto *item = qobject_cast<QQuickItem *>(object.data());
        item->setParentItem(window.contentItem());
        auto *surface = visualChild(item,"markdownSurface");
        auto *doc = item->property("document").value<MarkdownDocument *>();
        auto *notes = item->property("annotations").value<AnnotationModel *>();
        QVERIFY(surface && doc && notes);
        auto *text = surface->property("textDocument").value<QQuickTextDocument *>()->textDocument();
        window.show();
        item->forceActiveFocus();
        const QString source = "First **word** " + QString("filler ").repeated(15) + "\nNext";
        doc->resetContent("demo",source);
        QCoreApplication::processEvents();
        auto yAt = [&](int pos) {
            QVariant rect;
            QMetaObject::invokeMethod(item,"rectAt",Q_RETURN_ARG(QVariant,rect),Q_ARG(QVariant,pos));
            return rect.toRectF().y();
        };
        auto underlined = [&](int pos) {
            QTextCursor c(text);
            c.setPosition(doc->sourceToVisual(pos)+1);
            return c.charFormat().fontUnderline();
        };
        auto click = [&](QQuickItem *control) {
            QTest::mouseClick(&window,Qt::LeftButton,{},control->mapToScene(control->boundingRect().center()).toPoint());
        };
        const int next = source.indexOf("Next");
        const qreal base = yAt(next);
        const QString id = notes->add(8,12,"old","A");
        QVERIFY(notes->reply(id,"latest","B"));
        QTRY_VERIFY_WITH_TIMEOUT(underlined(8),1000);
        QVERIFY(underlined(11));
        QVERIFY(!underlined(5) && !underlined(14));
        auto *marker = visualChild(item,"annotationMarker:"+id);
        auto *panel = visualChild(item,"annotationPanel:"+id);
        QVERIFY(marker && panel && marker->isVisible() && !panel->isVisible());
        click(marker);
        QTRY_VERIFY_WITH_TIMEOUT(panel->isVisible(),1000);
        auto *history = visualChild(panel,"annotationHistory");
        auto *entry = visualChild(panel,"annotationEntry");
        QVERIFY(entry && history);
        QCOMPARE(entry->property("text").toString(),"latest");
        auto *latestQuote = visualChild(panel,"annotationQuote:0");
        QVERIFY(latestQuote && !latestQuote->isVisible());
        QVERIFY(!panel->property("expanded").toBool());
        click(history);
        QTRY_VERIFY_WITH_TIMEOUT(panel->property("expanded").toBool(),1000);
        auto *pastQuote = visualChild(panel,"annotationQuote:1");
        QVERIFY(pastQuote && pastQuote->isVisible());
        QVERIFY(pastQuote->property("text").toString().endsWith("word"));
        latestQuote = visualChild(panel,"annotationQuote:0");
        QVERIFY(latestQuote && !latestQuote->isVisible());
        QCOMPARE(yAt(next),base);
        click(history);
        item->setProperty("annotationMode","summary");
        QTRY_VERIFY_WITH_TIMEOUT(yAt(next) >= base + panel->height(),1000);
        QVERIFY(panel->isVisible() && !marker->isVisible());
        QVERIFY(panel->y() > yAt(next-1));
        const qreal collapsed = yAt(next);
        click(history);
        QTRY_VERIFY_WITH_TIMEOUT(yAt(next) > collapsed,1000);
        QVERIFY(yAt(next) >= panel->y()+panel->height());
        click(history);
        QTRY_COMPARE_WITH_TIMEOUT(yAt(next),collapsed,1000);
        const auto other = notes->add(0,5,"another");
        QTRY_VERIFY_WITH_TIMEOUT(yAt(next) > collapsed,1000);
        panel = visualChild(item,"annotationPanel:"+id);
        QVERIFY(panel);
        auto *second = visualChild(item,"annotationPanel:"+other);
        QVERIFY(second && second->y() >= panel->y()+panel->height());
        QVERIFY(notes->remove(other));
        item->setProperty("annotationMode","popup");
        QTRY_COMPARE_WITH_TIMEOUT(yAt(next),base,1000);
        QVERIFY(underlined(8));
        QCOMPARE(doc->markdown(),source);
        QVERIFY(!doc->canUndo());
        QVERIFY(doc->replace(0,0,"new "));
        QTRY_VERIFY_WITH_TIMEOUT(underlined(12) && !underlined(8),1000);
        item->setProperty("annotationMode","hidden");
        QTRY_VERIFY_WITH_TIMEOUT(!underlined(12),1000);
        item->setProperty("annotationMode","popup");
        QTRY_VERIFY_WITH_TIMEOUT(underlined(12),1000);
        QVERIFY(doc->replace(12,16,"gone"));
        QTRY_VERIFY_WITH_TIMEOUT(!underlined(12),1000);
        QVERIFY(doc->undo());
        QTRY_VERIFY_WITH_TIMEOUT(underlined(12),1000);
        item->setProperty("annotationMode","summary");
        QTRY_VERIFY_WITH_TIMEOUT(yAt(next+4) > base,1000);
        QVERIFY(doc->replace(12,16,"gone"));
        panel = visualChild(item,"annotationPanel:"+id);
        QVERIFY(panel);
        auto *pending = visualChild(item,"annotationPending");
        QVERIFY(pending);
        QTRY_VERIFY_WITH_TIMEOUT(pending->isVisible() && !panel->isVisible(),1000);
        QTRY_VERIFY_WITH_TIMEOUT(yAt(next+4) <= base,1000);
        doc->selectSource(0,3);
        click(pending);
        QTRY_VERIFY_WITH_TIMEOUT(panel->isVisible(),1000);
        auto *attach = visualChild(panel,"annotationReanchor");
        QVERIFY(attach && attach->isEnabled());
        click(attach);
        QTRY_VERIFY_WITH_TIMEOUT(!pending->isVisible() && underlined(1),1000);
        QCOMPARE(notes->threads().first().toMap()["currentQuote"].toString(),"new");
        item->setProperty("annotationMode","popup");
        const auto shared = notes->add(0,2,"same start");
        auto *badge = visualChild(item,"annotationMarker:"+id);
        auto *sharedPanel = visualChild(item,"annotationPanel:"+shared);
        QVERIFY(badge && sharedPanel);
        QTRY_VERIFY_WITH_TIMEOUT(badge->isVisible(),1000);
        click(badge);
        click(badge);
        QTRY_VERIFY_WITH_TIMEOUT(sharedPanel->isVisible(),1000);
        QVERIFY(notes->remove(shared));
        doc->resetContent("other","new");
        QTRY_VERIFY_WITH_TIMEOUT(!pending->isVisible() && !underlined(1),1000);
        QVERIFY(!visualChild(item,"annotationPanel:"+id));
        surface->forceActiveFocus();
        QTest::keyClick(&window,Qt::Key_M,Qt::ControlModifier|Qt::AltModifier);
        auto *draft = visualChild(item,"annotationDraft");
        QVERIFY(draft);
        QTRY_VERIFY_WITH_TIMEOUT(draft->hasActiveFocus(),1000);
        QTest::keyClick(&window,Qt::Key_Escape);
        QTRY_VERIFY_WITH_TIMEOUT(!draft->isVisible() && surface->hasActiveFocus(),1000);
    }
    void quoteAndDelete()
    {
        QQmlEngine engine;
        QQmlComponent component(&engine);
        component.setData("import QtQuick\nimport MarkdownKit\nMarkdownEditor {width: 600; height: 640; annotationMode: 'summary'}",
                          QUrl("qrc:/delete.qml"));
        QTRY_VERIFY(!component.isLoading());
        QQuickWindow window;
        window.resize(600,640);
        QScopedPointer<QObject> object(component.create());
        QVERIFY2(object,qPrintable(component.errorString()));
        auto *editor = qobject_cast<QQuickItem *>(object.data());
        editor->setParentItem(window.contentItem());
        auto *doc = editor->property("document").value<MarkdownDocument *>();
        auto *notes = editor->property("annotations").value<AnnotationModel *>();
        auto *surface = visualChild(editor,"markdownSurface");
        QVERIFY(surface && doc && notes);
        auto *text = surface->property("textDocument").value<QQuickTextDocument *>()->textDocument();
        window.show();
        doc->resetContent("doc","word\nnext");
        auto underlined = [&] {
            QTextCursor c(text);
            c.setPosition(1);
            return c.charFormat().fontUnderline();
        };
        auto click = [&](const QString &name) {
            // Wait for the confirmation row to finish reflowing before hit testing.
            QSignalSpy frame(&window,&QQuickWindow::frameSwapped);
            window.update();
            QTRY_VERIFY_WITH_TIMEOUT(!frame.isEmpty(),1000);
            auto *control = visualChild(editor,name);
            QVERIFY2(control && control->isVisible(),qPrintable(name));
            QTest::mouseClick(&window,Qt::LeftButton,{},control->mapToScene(control->boundingRect().center()).toPoint());
            QCoreApplication::processEvents();
        };
        const auto id = notes->add(0,4,"first");
        QTRY_VERIFY(underlined());
        QVERIFY(doc->replace(1,1,"!"));
        auto quote = [&]{ return visualChild(editor,"annotationQuote:0"); };
        QVERIFY(quote() && quote()->isVisible());
        QVERIFY(quote()->property("text").toString().endsWith("word"));
        QVERIFY(notes->reply(id,"second"));
        QVERIFY(quote() && !quote()->isVisible());
        QCoreApplication::processEvents();
        click("annotationDeleteEntry:0");
        click("annotationCancelEntry:0");
        QCOMPARE(notes->threads().first().toMap()["entries"].toList().size(),2);
        click("annotationDeleteEntry:0");
        click("annotationDeleteEntry:0");
        QCOMPARE(notes->threads().first().toMap()["entries"].toList().size(),1);
        QVERIFY(quote() && quote()->isVisible() && underlined());
        QVERIFY(notes->reply(id,"third"));
        QCoreApplication::processEvents();
        click("annotationDeleteThread");
        click("annotationCancelDelete");
        QCOMPARE(notes->threads().size(),1);
        click("annotationDeleteThread");
        click("annotationConfirmDelete");
        QTRY_VERIFY(notes->threads().isEmpty() && !underlined());
        QTRY_COMPARE(editor->property("_slots").value<QJSValue>().toVariant().toMap().size(),0);
        QCOMPARE(doc->markdown(),"w!ord\nnext");
    }
    void activeParagraph()
    {
        QQmlEngine engine;
        QQmlComponent component(&engine);
        component.setData("import QtQuick\nimport MarkdownKit\nMarkdownEditor {width: 600; height: 400}",QUrl("qrc:/paragraph.qml"));
        QTRY_VERIFY(!component.isLoading());
        QQuickWindow window;
        window.resize(600,400);
        QScopedPointer<QObject> object(component.create());
        QVERIFY2(object,qPrintable(component.errorString()));
        auto *item = qobject_cast<QQuickItem *>(object.data());
        item->setParentItem(window.contentItem());
        auto *surface = item->findChild<QQuickItem *>("markdownSurface");
        auto *doc = item->property("document").value<MarkdownDocument *>();
        QVERIFY(surface && doc);
        auto *text = surface->property("textDocument").value<QQuickTextDocument *>()->textDocument();
        window.show();
        surface->forceActiveFocus();
        QTRY_VERIFY(surface->hasActiveFocus());
        const QString original = "## Title\nfirst **bold** [link](url)\n> last";
        doc->resetContent("demo", original);
        QSignalSpy edited(doc, &MarkdownDocument::edited);
        QSignalSpy changed(doc, &MarkdownDocument::changed);
        const int version = doc->revision();
        const QString quote = QString(QChar(0x2502)) + " last";
        QTRY_COMPARE(text->toPlainText(), "## Title\nfirst bold link\n" + quote);
        QVERIFY(text->firstBlock().begin().fragment().charFormat().intProperty(QTextFormat::FontSizeAdjustment) > 0);
        const int inside = original.indexOf("bold") + 2;
        QVariant rect;
        QVERIFY(QMetaObject::invokeMethod(item,"rectAt",Q_RETURN_ARG(QVariant,rect),Q_ARG(QVariant,inside)));
        QTest::mouseClick(&window,Qt::LeftButton,{},surface->mapToScene(rect.toRectF().center()).toPoint());
        QTRY_COMPARE(text->toPlainText(), "Title\nfirst **bold** [link](url)\n" + quote);
        QCOMPARE(item->property("selectionStart").toInt(), inside);
        QCOMPARE(item->property("selectionEnd").toInt(), inside);
        QTextCursor caret(text);
        caret.setPosition(doc->sourceToVisual(inside));
        QVERIFY(caret.charFormat().fontWeight() >= QFont::Bold);
        QCOMPARE(text->firstBlock().blockFormat().headingLevel(),2);
        QTest::keyClick(&window,Qt::Key_Down);
        QTRY_COMPARE(text->toPlainText(),"Title\nfirst bold link\n> last");
        item->forceActiveFocus();
        QVERIFY(!surface->hasActiveFocus());
        QTRY_COMPARE(text->toPlainText(),"Title\nfirst bold link\n" + quote);
        QCOMPARE(doc->revision(), version);
        QCOMPARE(changed.count(), 0);
        QCOMPARE(edited.count(), 0);
        QVERIFY(!doc->canUndo());
        surface->forceActiveFocus();
        doc->selectSource(inside, original.indexOf("Title")+1);
        QCoreApplication::processEvents();
        QCOMPARE(item->property("selectionEnd").toInt(), inside);
        QCOMPARE(surface->property("cursorPosition").toInt(),4);
        doc->selectSource(inside-3,inside-3);
        QTest::keyClick(&window, Qt::Key_Backspace);
        QCOMPARE(doc->markdown(),"## Title\nfirst *bold** [link](url)\n> last");
        QCOMPARE(edited.count(),1);
        QVERIFY(doc->undo());
        QCOMPARE(doc->markdown(),original);
        QCOMPARE(item->property("selectionStart").toInt(),inside-3);
        QCOMPARE(text->toPlainText(), "Title\nfirst **bold** [link](url)\n" + quote);
    }
    void structureBoundaries()
    {
        QQmlEngine engine;
        QQmlComponent component(&engine);
        component.setData("import QtQuick\nimport MarkdownKit\nMarkdownEditor {width: 400; height: 300}",QUrl("qrc:/structure.qml"));
        QTRY_VERIFY(!component.isLoading());
        QQuickWindow window;
        QScopedPointer<QObject> object(component.create());
        QVERIFY2(object,qPrintable(component.errorString()));
        auto *item = qobject_cast<QQuickItem *>(object.data());
        item->setParentItem(window.contentItem());
        auto *surface = item->findChild<QQuickItem *>("markdownSurface");
        auto *doc = item->property("document").value<MarkdownDocument *>();
        QVERIFY(surface && doc);
        window.show();
        surface->forceActiveFocus();
        QTRY_VERIFY(surface->hasActiveFocus());
        for (const char c : QByteArray("- first")) QTest::keyClick(&window,c);
        QTest::keyClick(&window,Qt::Key_Return);
        QCOMPARE(doc->markdown(),"- first\n- ");
        QTest::keyClick(&window,Qt::Key_Return);
        QCOMPARE(doc->markdown(),"- first\n");
        doc->resetContent("demo","- [ ] next");
        QTest::keyClick(&window,Qt::Key_End);
        QTest::keyClick(&window,Qt::Key_Return,Qt::ControlModifier);
        QCOMPARE(doc->markdown(),"- [x] next");
        doc->resetContent("demo","## Title");
        QTest::keyClick(&window,Qt::Key_Backspace);
        QCOMPARE(doc->markdown(),"Title");
        doc->resetContent("demo","one\ntwo");
        surface->setProperty("cursorPosition",4);
        QTest::keyClick(&window,Qt::Key_Backspace);
        QCOMPARE(doc->markdown(),"onetwo");
    }
    void typingFormatAndClipboard()
    {
        QQmlEngine engine;
        QQmlComponent component(&engine);
        component.setData("import QtQuick\nimport MarkdownKit\nMarkdownEditor {width: 400; height: 300}",QUrl("qrc:/typing.qml"));
        QTRY_VERIFY(!component.isLoading());
        QQuickWindow window;
        QScopedPointer<QObject> object(component.create());
        QVERIFY2(object,qPrintable(component.errorString()));
        auto *item = qobject_cast<QQuickItem *>(object.data());
        item->setParentItem(window.contentItem());
        auto *surface = item->findChild<QQuickItem *>("markdownSurface");
        auto *doc = item->property("document").value<MarkdownDocument *>();
        QVERIFY(surface && doc);
        window.show();
        surface->forceActiveFocus();
        QTRY_VERIFY(surface->hasActiveFocus());
        QTest::keyClick(&window,Qt::Key_B,Qt::ControlModifier);
        QCOMPARE(doc->markdown(),"");
        QTest::keyClick(&window,'a');
        QTest::keyClick(&window,'b');
        QCOMPARE(doc->markdown(),"**ab**");
        QTest::keyClick(&window,Qt::Key_B,Qt::ControlModifier);
        QTest::keyClick(&window,'c');
        QCOMPARE(doc->markdown(),"**ab**c");
        if (QGuiApplication::platformName() == "offscreen") {
            QTest::keyClick(&window,Qt::Key_A,Qt::ControlModifier);
            QTest::keyClick(&window,Qt::Key_C,Qt::ControlModifier);
            QCOMPARE(QGuiApplication::clipboard()->text(),"abc");
            QGuiApplication::clipboard()->setText("## Title\r\n**body**");
            QTest::keyClick(&window,Qt::Key_V,Qt::ControlModifier);
            QCOMPARE(doc->markdown(),"## Title\n**body**");
            QCOMPARE(doc->displayText(),"Title\n**body**");
            item->forceActiveFocus();
            QVERIFY(!surface->hasActiveFocus());
            QTRY_COMPARE(doc->displayText(),"Title\nbody");
        }
    }
    void keyboardAndComposition()
    {
        QQmlEngine engine;
        QQmlComponent component(&engine);
        component.setData(R"QML(
            import QtQuick
            import MarkdownKit
            MarkdownEditor { width: 600; height: 400 }
        )QML", QUrl("qrc:/keys.qml"));
        QTRY_VERIFY(!component.isLoading());
        QQuickWindow window;
        window.resize(600,400);
        QScopedPointer<QObject> object(component.create());
        QVERIFY2(object, qPrintable(component.errorString()));
        auto *editor = qobject_cast<QQuickItem *>(object.data());
        editor->setParentItem(window.contentItem());
        auto *surface = editor->findChild<QQuickItem *>("markdownSurface");
        auto *doc = qvariant_cast<MarkdownDocument *>(editor->property("document"));
        QVERIFY(surface && doc);
        auto *text = surface->property("textDocument").value<QQuickTextDocument *>()->textDocument();
        window.show();
        surface->forceActiveFocus();
        QTRY_VERIFY(surface->hasActiveFocus());
        auto key = [&](Qt::Key k, Qt::KeyboardModifiers mods = {}) { QTest::keyClick(&window,k,mods); };
        auto type = [&](const QByteArray &s) {
            for (char ch : s) QTest::keyClick(&window,ch);
        };
        doc->resetContent("demo", "");
        type("## Title");
        QCOMPARE(doc->markdown(), "## Title");
        QCOMPARE(text->toPlainText(), "## Title");
        QCOMPARE(text->firstBlock().blockFormat().headingLevel(), 2);
        key(Qt::Key_Return);
        type("**ABC**");
        QCOMPARE(doc->markdown(),"## Title\n**ABC**");
        QCOMPARE(text->toPlainText(),"Title\n**ABC**");
        QTextCursor bold(text);
        bold.setPosition(text->lastBlock().position()+3);
        QVERIFY(bold.charFormat().fontWeight() >= QFont::Bold);
        key(Qt::Key_Return);
        QCOMPARE(text->toPlainText(),"Title\nABC\n");
        QVERIFY(text->firstBlock().next().begin().fragment().charFormat().fontWeight() >= QFont::Bold);
        type("- [ ] task");
        key(Qt::Key_Return);
        QCOMPARE(doc->markdown(),"## Title\n**ABC**\n- [ ] task\n- [ ] ");
        key(Qt::Key_Return);
        QCOMPARE(doc->markdown(),"## Title\n**ABC**\n- [ ] task\n");
        type("1. one");
        key(Qt::Key_Return);
        QVERIFY(doc->markdown().endsWith("1. one\n2. "));
        key(Qt::Key_Backspace);
        QVERIFY(doc->markdown().endsWith("1. one\n"));
        type("> quote");
        key(Qt::Key_Home);
        key(Qt::Key_Backspace);
        QVERIFY(doc->markdown().endsWith("\nquote"));
        doc->resetContent("demo","repeat repeat");
        key(Qt::Key_End);
        for (int i=0;i<6;++i) key(Qt::Key_Left,Qt::ShiftModifier);
        key(Qt::Key_B,Qt::ControlModifier);
        QCOMPARE(doc->markdown(), "repeat **repeat**");
        key(Qt::Key_Z,Qt::ControlModifier);
        QCOMPARE(doc->markdown(),"repeat repeat");
        QCOMPARE(surface->property("selectedText").toString(),"repeat");
        key(Qt::Key_I,Qt::ControlModifier);
        QCOMPARE(doc->markdown(),"repeat *repeat*");
        key(Qt::Key_I,Qt::ControlModifier);
        QCOMPARE(doc->markdown(),"repeat repeat");
        key(Qt::Key_S,Qt::ControlModifier | Qt::ShiftModifier);
        QCOMPARE(doc->markdown(),"repeat ~~repeat~~");
        key(Qt::Key_Z,Qt::ControlModifier);
        key(Qt::Key_Y,Qt::ControlModifier);
        QCOMPARE(doc->markdown(),"repeat ~~repeat~~");

        doc->resetContent("demo", "## Start\n%% custom");
        key(Qt::Key_End);
        QInputMethodEvent preedit("zhong", {});
        QCoreApplication::sendEvent(surface,&preedit);
        QCOMPARE(doc->markdown(), "## Start\n%% custom");
        QInputMethodEvent commit;
        commit.setCommitString(QString(QChar(0x4e2d)));
        QCoreApplication::sendEvent(surface,&commit);
        QTRY_COMPARE(doc->markdown(), QString("## Start") + QChar(0x4e2d) + "\n%% custom");
        QTRY_COMPARE(text->toPlainText(),doc->displayText());
        QCoreApplication::processEvents();
        doc->resetContent("demo","| A | B |\n| --- | --- |\n| one | two |");
        surface->setProperty("cursorPosition",2);
        key(Qt::Key_Tab);
        QCOMPARE(surface->property("selectedText").toString(),"B");
        key(Qt::Key_Tab);
        QCOMPARE(surface->property("selectedText").toString(),"one");
        type("new");
        key(Qt::Key_Tab);
        QCOMPARE(surface->property("selectedText").toString(),"two");
        key(Qt::Key_Tab);
        QVERIFY(doc->markdown().endsWith("| new | two |\n|  |  |"));
    }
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
        )QML", QUrl(QStringLiteral("qrc:/editor.qml")));
        QTRY_VERIFY(!component.isLoading());
        QVERIFY2(component.isReady(), qPrintable(component.errorString()));
        QScopedPointer<QObject> object(component.create());
        QVERIFY2(object, qPrintable(component.errorString()));
        auto *item = qobject_cast<QQuickItem *>(object.data());
        QVERIFY(item);
        auto *doc = qvariant_cast<MarkdownDocument *>(object->property("document"));
        QVERIFY(doc);
        QCOMPARE(doc->nodesByType(QStringLiteral("scene")).size(), 1);
        QVERIFY(doc->replace(15, 20, QStringLiteral("Qt")));
        QCOMPARE(doc->markdown(), QStringLiteral("%% scene\nhello Qt"));
    }
};
QTEST_MAIN(MarkdownQmlTest)
#include "tst_markdownqml.moc"
