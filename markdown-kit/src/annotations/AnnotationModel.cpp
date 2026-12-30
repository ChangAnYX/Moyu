#include "AnnotationModel.h"
#include "annotations/AnnotationAnchorMapper.h"
#include "MarkdownDocument.h"
#include <QDateTime>
#include "core/TextBoundary.h"
#include <QCryptographicHash>
#include <QUuid>
#include <algorithm>

namespace {
QString digest(const QString &text)
{
    return QString::fromLatin1(QCryptographicHash::hash(text.toUtf8(),QCryptographicHash::Sha256).toHex());
}

void appendEntry(QVariantMap &thread, const QString &kind, const QString &body, int revision,
                 const QString &author = {}, const QString &authorType = "system")
{
    auto entries = thread.value("entries").toList();
    entries.append(QVariantMap{{"id",QUuid::createUuid().toString(QUuid::WithoutBraces)},
        {"author",author},{"authorType",authorType},{"content",body},
        {"time",QDateTime::currentDateTimeUtc().toString(Qt::ISODateWithMs)},
        {"quote",thread.value("currentQuote",thread.value("quote"))},{"revision",revision},{"kind",kind}});
    thread["entries"] = entries;
}
}

AnnotationModel::AnnotationModel(QObject *parent) : QObject(parent) {}

void AnnotationModel::setDocument(MarkdownDocument *document)
{
    if (m_document == document) return;
    if (m_document) disconnect(m_document, nullptr, this, nullptr);
    m_threads.clear();
    m_previousAnchors.clear();
    m_document = document;
    m_documentId = document ? document->documentId() : QString();
    if (m_document) {
        connect(m_document, &MarkdownDocument::changed, this, &AnnotationModel::refreshThreads);
        connect(m_document, &MarkdownDocument::patched, this, &AnnotationModel::onPatch);
        connect(m_document, &MarkdownDocument::reset, this, [this] {
            if (!m_document) return;
            const QString newId = m_document->documentId();
            const auto text = m_document->markdown();
            QTextBoundaryFinder bounds(QTextBoundaryFinder::Grapheme,text);
            for (int i = 0; i < m_threads.size(); ++i) {
                auto t = m_threads[i].toMap();
                if (t.value("documentId").toString() == newId && !t["orphan"].toBool())
                    relocate(t, text, bounds);
                else
                    t["orphan"] = true;
                m_threads[i] = t;
            }
            m_documentId = newId;
            m_previousAnchors.clear();
            emit changed();
        });
    }
    emit documentChanged(); emit changed();
}

void AnnotationModel::refreshAnchor(QVariantMap &t, QTextBoundaryFinder &bounds) const
{
    const auto text = m_document->markdown();
    const int a = t["start"].toInt(), b = t["end"].toInt();
    auto valid = [&](int pos) {
        if (pos < 0 || pos > text.size()) return false;
        bounds.setPosition(pos);
        return bounds.isAtBoundary();
    };
    if (a>=b || !valid(a) || !valid(b)) { t["orphan"]=true; return; }
    t["currentQuote"] = text.mid(a,b-a);
    int left = qMax(0,a-32), right = qMin(int(text.size()),b+32);
    if (!valid(left)) left = bounds.toNextBoundary();
    if (!valid(right)) right = bounds.toPreviousBoundary();
    t["contextBefore"] = text.mid(left,a-left);
    t["contextAfter"] = text.mid(b,right-b);
    auto node = m_document->nodeAt(a);
    while (!node.isEmpty() && node["end"].toInt() < b)
        node = m_document->nodeById(node["parentId"].toString());
    t["nodeId"] = node.value("id");
    t["nodeOffset"] = a-node.value("start").toInt();
}

void AnnotationModel::refreshThreads()
{
    if (m_threads.isEmpty()) return;
    QTextBoundaryFinder bounds(QTextBoundaryFinder::Grapheme,m_document->markdown());
    for (auto &v : m_threads) {
        auto t = v.toMap();
        if (t["orphan"].toBool()) continue;
        refreshAnchor(t,bounds);
        v = t;
    }
    emit changed();
}

bool AnnotationModel::relocate(QVariantMap &t, const QString &text, QTextBoundaryFinder &bounds, bool exact) const
{
    const auto quote = t.value("currentQuote",t.value("quote")).toString();
    int pos = t.value("start",-1).toInt();
    t["orphan"] = true;
    if (quote.isEmpty()) return false;
    if (!exact || pos < 0 || text.mid(pos,quote.size()) != quote) {
        pos = text.indexOf(quote);
        if (pos < 0 || text.indexOf(quote,pos+1)>=0) return false;
    }
    t["start"] = pos;
    t["end"] = pos+quote.size();
    t["orphan"] = false;
    refreshAnchor(t,bounds);
    return !t["orphan"].toBool();
}

int AnnotationModel::indexOf(const QString &id) const
{
    for(int i=0;i<m_threads.size();++i) if(m_threads[i].toMap().value("id").toString()==id)return i;
    return -1;
}

QVariantMap AnnotationModel::anchorRange(int start,int end) const
{
    if (!m_document) return {};
    const QString text = m_document->markdown();
    if (!TextBoundary::range(text,start,end)) return {};
    if (start==end) {
        const auto &row = m_document->projection().blockAt(start);
        start = row.content;
        end = row.end;
    }
    if (start>=end || QStringView(text).mid(start,end-start).trimmed().isEmpty()) return {};
    return {{"start",start},{"end",end}};
}

QString AnnotationModel::add(int start,int end,const QString &content,const QString &author,
                             const QString &authorType)
{
    const auto range = anchorRange(start,end);
    if (range.isEmpty() || content.trimmed().isEmpty()) return {};
    start = range["start"].toInt();
    end = range["end"].toInt();
    const auto text = m_document->markdown();
    QTextBoundaryFinder bounds(QTextBoundaryFinder::Grapheme,text);
    const QString id = QUuid::createUuid().toString(QUuid::WithoutBraces);
    QVariantMap t{{"id",id},{"documentId",m_document->documentId()},{"start",start},{"end",end},
        {"quote",text.mid(start,end-start)},{"baseRevision",m_document->revision()},
        {"orphan",false},{"resolved",false},{"mode","popup"}};
    refreshAnchor(t,bounds);
    if (t["orphan"].toBool()) return {};
    appendEntry(t,"comment",content,m_document->revision(),author,authorType);
    m_threads.append(t);
    emit changed();
    return id;
}

bool AnnotationModel::reply(const QString &id,const QString &content,const QString &author,
                            const QString &authorType)
{
    const int i = indexOf(id);
    if (i<0 || content.trimmed().isEmpty() || !m_document) return false;
    auto t = m_threads[i].toMap();
    if (t["documentId"]!=m_documentId) return false;
    appendEntry(t,"reply",content,m_document->revision(),author,authorType);
    t["resolved"] = false;
    m_threads[i] = t;
    emit changed();
    return true;
}

bool AnnotationModel::setMode(const QString &id,const QString &mode)
{
    static const QStringList valid{"popup","summary","marker","hidden"};
    const auto placement = mode == "timeline" ? QStringLiteral("summary") : mode;
    const int i = indexOf(id);
    if (i < 0 || !valid.contains(placement)) return false;
    auto thread = m_threads[i].toMap();
    thread["mode"] = placement;
    m_threads[i] = thread;
    emit changed();
    return true;
}
bool AnnotationModel::resolve(const QString &id,bool resolved,const QString &author)
{
    const int i = indexOf(id);
    if (i<0 || !m_document) return false;
    auto t = m_threads[i].toMap();
    if (t["documentId"]!=m_documentId) return false;
    if (t["resolved"].toBool() == resolved) return true;
    t["resolved"] = resolved;
    appendEntry(t,resolved ? "resolution" : "reopen",resolved ? tr("已解决") : tr("重新打开"),
                m_document->revision(),author,author.isEmpty() ? "system" : "user");
    m_threads[i] = t;
    emit changed();
    return true;
}

bool AnnotationModel::remove(const QString &id)
{
    const int i = indexOf(id);
    if (!m_document || i<0 || m_threads[i].toMap()["documentId"] != m_documentId) return false;
    for (auto &saved : m_previousAnchors) saved.remove(id);
    m_threads.removeAt(i);
    emit changed();
    return true;
}

bool AnnotationModel::removeEntry(const QString &id, const QString &entryId)
{
    const int i = indexOf(id);
    if (!m_document || i<0 || entryId.isEmpty()) return false;
    auto thread = m_threads[i].toMap();
    if (thread["documentId"] != m_documentId) return false;
    auto entries = thread["entries"].toList();
    const auto it = std::find_if(entries.cbegin(),entries.cend(),[&](const QVariant &entry) {
        return entry.toMap().value("id").toString() == entryId;
    });
    if (it == entries.cend()) return false;
    if (entries.size() == 1) return remove(id);
    entries.removeAt(it-entries.cbegin());
    thread["entries"] = entries;
    // A reply reopens a thread; relocating it does not affect resolution.
    bool resolved = false;
    for (const auto &entry : entries) {
        const auto kind = entry.toMap().value("kind").toString();
        if (kind == "resolution") resolved = true;
        else if (kind == "reply" || kind == "reopen") resolved = false;
    }
    thread["resolved"] = resolved;
    m_threads[i] = thread;
    emit changed();
    return true;
}

bool AnnotationModel::reanchor(const QString &id,int start,int end)
{
    const int i = indexOf(id);
    if (i<0 || start==end || anchorRange(start,end).isEmpty()) return false;
    auto t = m_threads[i].toMap();
    if (t["documentId"] != m_documentId) return false;
    QTextBoundaryFinder bounds(QTextBoundaryFinder::Grapheme,m_document->markdown());
    for (auto &saved : m_previousAnchors) saved.remove(id);
    t["start"] = start;
    t["end"] = end;
    t["orphan"] = false;
    refreshAnchor(t,bounds);
    appendEntry(t,"system",tr("已重新定位"),m_document->revision());
    m_threads[i] = t;
    emit changed();
    return true;
}

QVariantMap AnnotationModel::snapshot() const
{
    QVariantList threads;
    for (const auto &t : m_threads)
        if (t.toMap()["documentId"] == m_documentId) threads.append(t);
    return {{"documentId",m_documentId},{"threads",threads},
            {"fingerprint",m_document ? digest(m_document->markdown()) : QString()}};
}

bool AnnotationModel::restore(const QVariantMap &snapshot)
{
    if (!m_document || snapshot.value("documentId").toString() != m_document->documentId()) return false;
    if (!snapshot.contains("threads") || !snapshot.value("threads").canConvert<QVariantList>()) return false;
    const bool exact = snapshot.value("fingerprint") == digest(m_document->markdown());
    QSet<QString> ids;
    const auto incoming = snapshot.value("threads").toList();
    QVariantList validated;
    const QString text = m_document->markdown();
    QTextBoundaryFinder bounds(QTextBoundaryFinder::Grapheme,text);
    for (const auto &value : incoming) {
        auto thread = value.toMap();
        if (thread.value("id").toString().isEmpty() || thread.value("entries").toList().isEmpty()) return false;
        if (thread.contains("documentId") && thread["documentId"]!=m_documentId) return false;
        const auto id = thread["id"].toString();
        if (ids.contains(id)) return false;
        ids.insert(id);
        if (!thread.contains("mode")) thread["mode"] = "popup";
        if (thread.value("mode") == "timeline") thread["mode"] = "summary";
        if (!QStringList{"popup","summary","hidden","marker"}.contains(thread["mode"].toString())) return false;
        auto entries = thread["entries"].toList();
        QSet<QString> entryIds;
        for (auto &value : entries) {
            auto entry = value.toMap();
            if (entry["content"].toString().trimmed().isEmpty()) return false;
            QString entryId = entry.value("id").toString();
            if (entryId.isEmpty()) entryId = QUuid::createUuid().toString(QUuid::WithoutBraces);
            if (entryIds.contains(entryId)) return false;
            entryIds.insert(entryId);
            entry["id"] = entryId;
            value = entry;
        }
        thread["entries"] = entries;
        thread["documentId"] = m_document->documentId();
        if (!thread["orphan"].toBool()) relocate(thread, text, bounds, exact);
        validated << thread;
    }
    m_threads = validated;
    m_documentId = m_document->documentId();
    m_previousAnchors.clear();
    emit changed();
    return true;
}

void AnnotationModel::onPatch(int start,const QString&removed,const QString&inserted,int moveTo,int historyId,bool undo)
{
    const auto savedAnchors = m_previousAnchors.take(historyId);
    const AnnotationAnchorMapper mapper{start, int(removed.size()), int(inserted.size()), moveTo};
    for(int i=0;i<m_threads.size();++i){auto t=m_threads[i].toMap();
        const QString id = t.value("id").toString();
        if (undo && savedAnchors.contains(id)) {
            const auto saved = savedAnchors.value(id);
            t["start"] = saved.value("start");
            t["end"] = saved.value("end");
            t["orphan"] = false;
            m_threads[i] = t;
            continue;
        }
        if(t.value("orphan").toBool())continue;
        int a=t.value("start").toInt(),b=t.value("end").toInt();
        if (!undo && historyId && removed.size()>0 && start<b && start+removed.size()>a)
            m_previousAnchors[historyId].insert(id,{{"start",a},{"end",b}});
        if (mapper.update(a,b)) {
            t["start"] = a;
            t["end"] = b;
        } else {
            t["orphan"] = true;
        }
        m_threads[i]=t;
    }
    // Refresh quotes and notify only after every patch of the group has landed.
}
