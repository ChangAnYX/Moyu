#include "AnnotationModel.h"
#include "MarkdownDocument.h"
#include <QDateTime>
#include <QRegularExpression>
#include <QUuid>
#include <algorithm>

AnnotationModel::AnnotationModel(QObject *parent) : QObject(parent) {}

void AnnotationModel::setDocument(MarkdownDocument *document)
{
    if (m_document == document) return;
    if (m_document) disconnect(m_document, nullptr, this, nullptr);
    m_document = document;
    m_documentId = document ? document->documentId() : QString();
    if (m_document) {
        connect(m_document, &MarkdownDocument::patched, this, &AnnotationModel::onPatch);
        connect(m_document, &MarkdownDocument::reset, this, [this] {
            if (!m_document) return;
            const QString newId = m_document->documentId();
            for (int i = 0; i < m_threads.size(); ++i) {
                auto t = m_threads[i].toMap();
                if (t.value("documentId").toString() == newId)
                    relocate(t, m_document->markdown());
                else
                    t["orphan"] = true;
                m_threads[i] = t;
            }
            m_documentId = newId;
            m_orphanedByHistory.clear();
            emit changed();
        });
    }
    emit documentChanged(); emit changed();
}

bool AnnotationModel::relocate(QVariantMap &t, const QString &text) const
{
    const QString quote = t.value("quote").toString();
    if (quote.isEmpty()) { t["orphan"] = true; return false; }
    const int oldStart = t.value("start").toInt();
    if (oldStart >= 0 && oldStart + quote.size() <= text.size() && text.mid(oldStart, quote.size()) == quote) {
        t["end"] = oldStart + quote.size(); t["orphan"] = false; return true;
    }
    const int first = text.indexOf(quote);
    if (first < 0 || text.indexOf(quote, first + 1) >= 0) { t["orphan"] = true; return false; }
    t["start"] = first; t["end"] = first + quote.size(); t["orphan"] = false; return true;
}

int AnnotationModel::indexOf(const QString &id) const
{
    for(int i=0;i<m_threads.size();++i) if(m_threads[i].toMap().value("id").toString()==id)return i;
    return -1;
}

QString AnnotationModel::add(int start, int end, const QString &content, const QString &author)
{
    if(!m_document || start<0 || end<start || end>m_document->markdown().size() || content.trimmed().isEmpty())return {};
    const QString id=QUuid::createUuid().toString(QUuid::WithoutBraces);
    const QString quote=m_document->markdown().mid(start,end-start);
    QVariantMap entry{{"author",author},{"content",content},{"time",QDateTime::currentDateTimeUtc().toString(Qt::ISODateWithMs)},{"quote",quote},{"revision",m_document->revision()},{"kind","comment"}};
    m_threads<<QVariantMap{{"id",id},{"documentId",m_document->documentId()},{"start",start},{"end",end},{"quote",quote},{"orphan",false},{"resolved",false},{"mode","popup"},{"entries",QVariantList{entry}}};
    emit changed(); return id;
}

bool AnnotationModel::reply(const QString &id,const QString &content,const QString &author)
{
    const int i=indexOf(id); if(i<0||content.trimmed().isEmpty()||!m_document)return false;
    auto t=m_threads[i].toMap(); auto entries=t.value("entries").toList();
    entries<<QVariantMap{{"author",author},{"content",content},{"time",QDateTime::currentDateTimeUtc().toString(Qt::ISODateWithMs)},{"quote",t.value("quote")},{"revision",m_document->revision()},{"kind","reply"}};
    t["entries"]=entries;t["resolved"]=false;m_threads[i]=t;emit changed();return true;
}

bool AnnotationModel::setMode(const QString &id,const QString &mode)
{
    static const QStringList valid{"popup","summary","timeline","hidden"};const int i=indexOf(id);if(i<0||!valid.contains(mode))return false;auto t=m_threads[i].toMap();t["mode"]=mode;m_threads[i]=t;emit changed();return true;
}
bool AnnotationModel::resolve(const QString&id,bool resolved){const int i=indexOf(id);if(i<0)return false;auto t=m_threads[i].toMap();t["resolved"]=resolved;m_threads[i]=t;emit changed();return true;}
bool AnnotationModel::remove(const QString&id){const int i=indexOf(id);if(i<0)return false;m_threads.removeAt(i);emit changed();return true;}
bool AnnotationModel::reanchor(const QString&id,int start,int end){if(!m_document||start<0||end<start||end>m_document->markdown().size())return false;const int i=indexOf(id);if(i<0)return false;auto t=m_threads[i].toMap();t["start"]=start;t["end"]=end;t["quote"]=m_document->markdown().mid(start,end-start);t["orphan"]=false;m_threads[i]=t;emit changed();return true;}
QVariantMap AnnotationModel::snapshot() const{return {{"documentId",m_documentId},{"threads",m_threads}};}
bool AnnotationModel::restore(const QVariantMap&s){if(!m_document||s.value("documentId").toString()!=m_document->documentId())return false;const QVariantList incoming=s.value("threads").toList();QVariantList validated;const QString text=m_document->markdown();for(const auto &v:incoming){auto t=v.toMap();if(t.value("id").toString().isEmpty()||t.value("entries").toList().isEmpty())return false;t["documentId"]=m_document->documentId();relocate(t,text);validated<<t;}m_threads=validated;m_documentId=m_document->documentId();m_orphanedByHistory.clear();emit changed();return true;}

void AnnotationModel::onPatch(int start,const QString&removed,const QString&inserted,int moveTo,int historyId,bool undo)
{
    if (undo && m_orphanedByHistory.contains(historyId)) {
        const QVariantMap saved = m_orphanedByHistory.take(historyId);
        const int index = indexOf(saved.value("id").toString());
        if (index >= 0) m_threads[index] = saved;
    }
    if (!undo) m_orphanedByHistory.remove(historyId);
    const int oldEnd=start+removed.size();const int delta=inserted.size()-removed.size();
    for(int i=0;i<m_threads.size();++i){auto t=m_threads[i].toMap();if(t.value("orphan").toBool())continue;int a=t.value("start").toInt(),b=t.value("end").toInt();
        if(moveTo>=0){const int len=removed.size();auto mapPoint=[&](int p){if(p>=start&&p<=oldEnd)return moveTo+(p-start);if(p>oldEnd)p-=len;if(p>=moveTo)p+=len;return p;};a=mapPoint(a);b=mapPoint(b);}
        else if(oldEnd<=a){a+=delta;b+=delta;}
        else if(start>=b){}
        else if(start<=a&&oldEnd>=b){
            if (!undo && historyId) { QVariantMap saved = t; saved["start"] = a; saved["end"] = b; m_orphanedByHistory.insert(historyId, saved); }
            t["orphan"]=true;
        }
        else {if(start<=a)a=start+inserted.size();if(oldEnd<b)b+=delta;else b=start+inserted.size();if(b<a)b=a;}
        if (!t.value("orphan").toBool()) {
            t["start"]=a;t["end"]=b;
            if (moveTo < 0 && a >= 0 && b <= m_document->markdown().size()) {
                const QString current = m_document->markdown().mid(a, b-a);
                if (current == t.value("quote").toString()) t["quote"] = current;
            }
        }
        m_threads[i]=t;
    }
    emit changed();
}
