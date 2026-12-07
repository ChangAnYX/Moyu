#include <QCoreApplication>
#include <QFile>
#include <QJSEngine>
#include <QJSValue>
#include <QRegularExpression>
#include <QDebug>
#include "domain/StoryTimeline.h"

int main(int argc, char *argv[])
{
    QCoreApplication app(argc, argv);
    QFile file(QStringLiteral(":/api/Utils.js"));
    if (!file.open(QIODevice::ReadOnly)) {
        qCritical() << "Could not open Utils.js";
        return 1;
    }

    QString source = QString::fromUtf8(file.readAll());
    source.remove(QRegularExpression(QStringLiteral("^\\.pragma library\\s*")));
    source += QString::fromUtf8(R"JS(
        (function () {
            function check(value, message) {
                if (!value) throw new Error(message);
            }
            check(unwrap({code: 200, data: {id: "idea-1"}, message: ""}).id === "idea-1",
                  "Successful response lost data");
            for (const code of [400, 404, 500]) {
                let error;
                try {
                    unwrap({code: code, data: {field: "title"}, message: "backend detail"});
                } catch (caught) {
                    error = caught;
                }
                check(error && error.code === code && error.data.field === "title",
                      "Error code or data was lost");
                check(userMessage(error, "fallback", {
                    400: "invalid", 404: "missing", 500: "storage"
                }) === ({400: "invalid", 404: "missing", 500: "storage"})[code],
                      "Wrong user-facing error message");
            }
            let malformed;
            try { unwrap({code: "200", data: {}}); }
            catch (caught) { malformed = caught; }
            check(malformed && malformed.code === 500, "Malformed response was accepted");
            check(userMessage({code: 409}, "fallback", {}) === "fallback",
                  "Unexpected code did not use fallback");
            return true;
        })()
    )JS");

    QJSEngine engine;
    const QJSValue result = engine.evaluate(source, QStringLiteral("Utils.js"));
    if (result.isError() || !result.toBool()) {
        qCritical() << "Utils.js tests failed:" << result.toString();
        return 1;
    }

    QFile projectionFile(QStringLiteral(WORKSPACE_PROJECTION_FILE));
    if (!projectionFile.open(QIODevice::ReadOnly)) {
        qCritical() << "Could not open WorkspaceProjection.js";
        return 1;
    }
    const QJSValue projectionSource = engine.evaluate(
        QString::fromUtf8(projectionFile.readAll()), QStringLiteral("WorkspaceProjection.js"));
    if (projectionSource.isError()) {
        qCritical() << "WorkspaceProjection.js failed to load:" << projectionSource.toString();
        return 1;
    }
    const QJSValue board = engine.evaluate(QString::fromUtf8(R"JS(
        dashboardData(
            [{id: "p1", name: "A", profile_kind: "character"},
             {id: "p2", name: "B", profile_kind: "character"}],
            [{id: "c1", title: "Chapter"}],
            [{chapter_id: "c1", effects: [
                {type: "character", targetId: "p1"},
                {type: "relation", targetId: "r1"}]},
             {chapter_id: "c1", effects: [
                {type: "knowledge", targetId: "p2"},
                {type: "lore", targetId: "l1"}]}],
            [{id: "r1", from_kind: "character", from_id: "p1",
              to_kind: "character", to_id: "p2"}], [], [], [])
    )JS"), QStringLiteral("dashboardData fixture"));
    const QJSValue chapter = board.property(QStringLiteral("chapters")).property(0);
    if (board.isError() || chapter.property(QStringLiteral("changedIds"))
            .property(QStringLiteral("length")).toInt() != 2
        || chapter.property(QStringLiteral("relations")).toInt() != 1
        || chapter.property(QStringLiteral("lore")).toInt() != 1
        || !chapter.property(QStringLiteral("crossing")).toBool()) {
        qCritical() << "Dashboard projection tests failed:" << board.toString();
        return 1;
    }

    StoryTimeline timeline;
    const QVariantMap persona{{QStringLiteral("id"), QStringLiteral("p1")},
                              {QStringLiteral("name"), QStringLiteral("A")},
                              {QStringLiteral("initial_stage"), QStringLiteral("start")}};
    const QVariantMap lore{{QStringLiteral("id"), QStringLiteral("l1")},
                           {QStringLiteral("initial_state"), QStringLiteral("closed")}};
    const QVariantMap relation{{QStringLiteral("id"), QStringLiteral("r1")},
                               {QStringLiteral("label"), QStringLiteral("Bond")},
                               {QStringLiteral("initial_active"), false}};
    const QVariantList events{
        QVariantMap{{QStringLiteral("id"), QStringLiteral("e1")},
                    {QStringLiteral("chapter_id"), QStringLiteral("c1")},
                    {QStringLiteral("event_order"), 0},
                    {QStringLiteral("title"), QStringLiteral("Change")},
                    {QStringLiteral("effects"), QVariantList{
                        QVariantMap{{QStringLiteral("type"), QStringLiteral("character")},
                                    {QStringLiteral("targetId"), QStringLiteral("p1")},
                                    {QStringLiteral("field"), QStringLiteral("stage")},
                                    {QStringLiteral("value"), QStringLiteral("middle")}},
                        QVariantMap{{QStringLiteral("type"), QStringLiteral("knowledge")},
                                    {QStringLiteral("targetId"), QStringLiteral("p1")},
                                    {QStringLiteral("observerId"), QStringLiteral("reader")},
                                    {QStringLiteral("value"), QStringLiteral("knows")}}}}},
        QVariantMap{{QStringLiteral("id"), QStringLiteral("e2")},
                    {QStringLiteral("chapter_id"), QStringLiteral("c1")},
                    {QStringLiteral("event_order"), 1},
                    {QStringLiteral("title"), QStringLiteral("World")},
                    {QStringLiteral("effects"), QVariantList{
                        QVariantMap{{QStringLiteral("type"), QStringLiteral("lore")},
                                    {QStringLiteral("targetId"), QStringLiteral("l1")},
                                    {QStringLiteral("field"), QStringLiteral("state")},
                                    {QStringLiteral("value"), QStringLiteral("open")}},
                        QVariantMap{{QStringLiteral("type"), QStringLiteral("relation")},
                                    {QStringLiteral("targetId"), QStringLiteral("r1")},
                                    {QStringLiteral("operation"), QStringLiteral("start")},
                                    {QStringLiteral("state"), QStringLiteral("trusted")}}}}},
        QVariantMap{{QStringLiteral("id"), QStringLiteral("e3")},
                    {QStringLiteral("chapter_id"), QStringLiteral("c2")},
                    {QStringLiteral("event_order"), 0},
                    {QStringLiteral("title"), QStringLiteral("End")},
                    {QStringLiteral("effects"), QVariantList{
                        QVariantMap{{QStringLiteral("type"), QStringLiteral("death")},
                                    {QStringLiteral("targetId"), QStringLiteral("p1")}}}}}};
    const QVariantMap progression = timeline.characterProgression(persona, events, {});
    const QVariantList nodes = progression.value(QStringLiteral("events")).toList();
    if (nodes.size() != 2
        || nodes.first().toMap().value(QStringLiteral("beforeState")).toMap()
               .value(QStringLiteral("stage")).toString() != QStringLiteral("start")
        || nodes.first().toMap().value(QStringLiteral("afterState")).toMap()
               .value(QStringLiteral("stage")).toString() != QStringLiteral("middle")
        || progression.value(QStringLiteral("latestState")).toMap()
               .value(QStringLiteral("lifeStatus")).toString() != QStringLiteral("deceased")
        || timeline.characterState(persona, events,
               {{QStringLiteral("chapterId"), QStringLiteral("c1")},
                {QStringLiteral("order"), 0},
                {QStringLiteral("side"), QStringLiteral("before")}})
               .value(QStringLiteral("stage")).toString() != QStringLiteral("start")
        || timeline.loreState(lore, events,
               {{QStringLiteral("chapterId"), QStringLiteral("__latest__")}})
               .value(QStringLiteral("state")).toString() != QStringLiteral("open")
        || !timeline.relationState(relation, events,
               {{QStringLiteral("chapterId"), QStringLiteral("c1")},
                {QStringLiteral("order"), 1},
                {QStringLiteral("side"), QStringLiteral("after")}})
               .value(QStringLiteral("active")).toBool()) {
        qCritical() << "Story timeline projection tests failed";
        return 1;
    }
    qInfo() << "API logic tests passed";
    return 0;
}
