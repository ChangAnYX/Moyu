#include "MarkdownRevision.h"
#include "RevisionDiff.h"
#include "core/TextBoundary.h"
#include <QDateTime>
#include <QScopedValueRollback>

MarkdownRevision::MarkdownRevision(QObject *parent) : QObject(parent)
{
    connect(&m_stream,&MarkdownStream::markdownChanged,this,[this] {
        if (!m_running) return;
        m_proposed=m_stream.markdown();
        emit changed();
    });
}

void MarkdownRevision::clearSession()
{
    if (m_running) m_stream.cancel(m_token);
    m_token.clear();
    m_running=m_partial=m_stale=false;
    m_changes.clear();
    m_history.clear();
    m_accepted.clear();
    m_proposed.clear();
    m_baseRevision=-1;
    emit changed();
}

void MarkdownRevision::setDocument(MarkdownDocument *doc)
{
    if (m_document==doc) return;
    if (m_document) disconnect(m_document,nullptr,this,nullptr);
    m_document=doc;
    if (doc) {
        connect(doc,&QObject::destroyed,this,&MarkdownRevision::clearSession);
        connect(doc,&MarkdownDocument::reset,this,&MarkdownRevision::clearSession);
        connect(doc,&MarkdownDocument::changed,this,[this] {
            if (m_applying || m_stale || (!m_running && m_changes.isEmpty()) || current()) return;
            m_stale=true;
            if (m_running) {
                m_running=false;
                m_stream.cancel(m_token);
            }
            emit changed();
        });
    }
    clearSession();
}

bool MarkdownRevision::current() const
{
    return m_document && !m_stale && m_document->documentId()==m_documentId
        && m_document->revision()==m_baseRevision;
}

QString MarkdownRevision::begin(int start,int end)
{
    return beginCandidate(start,end,"revision");
}

QString MarkdownRevision::beginCandidate(int start,int end,const QString &mode)
{
    if (!m_document || m_applying || !TextBoundary::range(m_document->markdown(),start,end)
        || (mode!="revision" && mode!="insert" && mode!="scene")
        || (mode=="insert" && start!=end)) return {};
    m_running=false;
    m_start=start;
    m_end=end;
    m_mode=mode;
    m_baseRevision=m_document->revision();
    m_documentId=m_document->documentId();
    m_proposed.clear();
    m_changes.clear();
    m_accepted.clear();
    m_partial=m_stale=false;
    m_stream.setRules(m_document->rules());
    m_token=m_stream.begin();
    m_running=true;
    emit changed();
    return m_token;
}

bool MarkdownRevision::append(const QString &token,const QString &text)
{
    return m_running && current() && m_stream.append(token,text);
}

bool MarkdownRevision::finish(const QString &token)
{
    if (!m_running || !current() || token!=m_token) return false;
    m_running=false;
    if (!m_stream.finish(token)) return false;
    m_proposed=m_stream.markdown();
    m_changes=revisionDiff(*m_document,m_start,m_end,m_proposed);
    emit changed();
    return true;
}

bool MarkdownRevision::cancel(const QString &token)
{
    if (!m_running || token!=m_token || !m_stream.cancel(token)) return false;
    m_running=false;
    m_proposed.clear();
    emit changed();
    return true;
}

bool MarkdownRevision::compare(int start,int end,const QString &text)
{
    const QString token=begin(start,end);
    return !token.isEmpty() && append(token,text) && finish(token);
}

void MarkdownRevision::record(const QVariantMap &change,const QString &status)
{
    auto event=change;
    event["status"]=status;
    event["documentId"]=m_documentId;
    event["baseRevision"]=m_baseRevision;
    event["time"]=QDateTime::currentDateTimeUtc().toString(Qt::ISODateWithMs);
    event["mode"]=m_mode;
    m_history.prepend(event);
}

bool MarkdownRevision::decide(const QString &id,bool accept)
{
    if (m_running || m_applying || (accept && !current())) return false;
    if (accept && m_accepted.contains(id)) return true;
    int index=0;
    if (!id.isEmpty()) {
        while (index<m_changes.size() && m_changes.at(index).toMap()["id"]!=id) ++index;
        if (index==m_changes.size()) return false;
    }
    if (m_changes.isEmpty()) return id.isEmpty();
    const int count=id.isEmpty() ? int(m_changes.size()) : 1;
    const auto selected=m_changes.mid(index,count);
    const auto first=selected.first().toMap();
    int delta=0;
    if (accept) {
        QScopedValueRollback guard(m_applying,true);
        if (first["action"]=="move") {
            if (!m_document->moveNode(first["nodeId"].toString(),first["targetId"].toString(),
                                      first["earlier"].toBool())) return false;
        } else {
            QVector<SourceChange> edits;
            for (const auto &v : selected) {
                const auto c=v.toMap();
                edits.append({c["start"].toInt(),c["end"].toInt(),c["after"].toString()});
                delta+=edits.last().text.size()-(edits.last().end-edits.last().start);
            }
            const int pos=edits.first().start+edits.first().text.size();
            if (!m_document->transactMany(edits,{edits.first().start,edits.first().end},{pos,pos})) return false;
        }
    }
    for (const auto &v : selected) {
        record(v.toMap(),accept ? "accepted" : "rejected");
        if (accept) m_accepted.insert(v.toMap()["id"].toString());
    }
    m_changes.remove(index,count);
    m_partial=true;
    if (accept) {
        ++m_baseRevision;
        m_stale=!current();
        for (int i=index;delta && i<m_changes.size();++i) {
            auto c=m_changes.at(i).toMap();
            c["start"]=c["start"].toInt()+delta;
            c["end"]=c["end"].toInt()+delta;
            m_changes[i]=c;
        }
    }
    emit changed();
    return true;
}

bool MarkdownRevision::acceptChange(const QString &id) { return !id.isEmpty() && decide(id,true); }
bool MarkdownRevision::rejectChange(const QString &id) { return !id.isEmpty() && decide(id,false); }
bool MarkdownRevision::acceptAll() { return decide({},true); }
bool MarkdownRevision::rejectAll() { return m_running ? cancel(m_token) : decide({},false); }

bool MarkdownRevision::applyWhole(bool below)
{
    if (!wholeCandidate() || !current() || m_applying || (below && m_proposed.isEmpty())) return false;
    if (!below && m_changes.first().toMap()["action"]=="move") return acceptAll();
    const QString source=m_document->markdown();
    int start=m_start, end=m_end;
    QString text=m_proposed;
    if (below) {
        int lf=source.indexOf('\n',qMax(m_start,m_end-1));
        start=end=lf<0 ? source.size() : lf;
        if (lf>0 && source[lf-1]=='\r') --start;
        end=start;
        const QString nl=source.contains("\r\n") ? "\r\n" : "\n";
        text.prepend(nl+nl);
    }
    {
        QScopedValueRollback guard(m_applying,true);
        if (!m_document->replace(start,end,text)) return false;
    }
    record({{"start",start},{"end",end},{"before",source.mid(start,end-start)},{"after",text}},
           below ? "inserted" : "replaced");
    ++m_baseRevision;
    m_changes.clear();
    emit changed();
    return true;
}

bool MarkdownRevision::insertBelow() { return applyWhole(true); }
bool MarkdownRevision::replaceOriginal() { return applyWhole(false); }
