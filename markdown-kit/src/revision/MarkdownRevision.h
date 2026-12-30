#pragma once

#include <QObject>
#include <QVariantList>
#include <QString>
#include <QQmlEngine>
#include <QtQmlIntegration/qqmlintegration.h>
#include "MarkdownDocument.h"
#include "MarkdownStream.h"
class MarkdownRevision : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    Q_PROPERTY(MarkdownDocument *document READ document WRITE setDocument NOTIFY changed)
    Q_PROPERTY(QVariantList changes READ changes NOTIFY changed)
    Q_PROPERTY(bool stale READ stale NOTIFY changed)
    Q_PROPERTY(bool running READ running NOTIFY changed)
    Q_PROPERTY(QString proposedMarkdown READ proposedMarkdown NOTIFY changed)
    Q_PROPERTY(QVariantList history READ history NOTIFY changed)
    Q_PROPERTY(int start READ start NOTIFY changed)
    Q_PROPERTY(bool wholeCandidate READ wholeCandidate NOTIFY changed)
    Q_PROPERTY(QString mode READ mode NOTIFY changed)
public:
    QVariantList history() const { return m_history; }
    int start() const { return m_start; }
    bool wholeCandidate() const { return !m_partial && !m_changes.isEmpty() && !m_stale; }
    QString mode() const { return m_mode; }
    Q_INVOKABLE QString beginCandidate(int start,int end,const QString &mode);
    Q_INVOKABLE bool insertBelow();
    Q_INVOKABLE bool replaceOriginal();
    explicit MarkdownRevision(QObject *parent=nullptr);
    MarkdownDocument *document() const{return m_document;}
    void setDocument(MarkdownDocument *document);
    QVariantList changes() const{return m_changes;}
    bool stale() const{return m_stale;}
    bool running() const{return m_running;}
    QString proposedMarkdown() const{return m_proposed;}
    Q_INVOKABLE QString begin(int start,int end);
    Q_INVOKABLE bool append(const QString &token,const QString &text);
    Q_INVOKABLE bool finish(const QString &token);
    Q_INVOKABLE bool cancel(const QString &token);
    Q_INVOKABLE bool compare(int start,int end,const QString &text);
    Q_INVOKABLE bool acceptChange(const QString &id);
    Q_INVOKABLE bool rejectChange(const QString &id);
    Q_INVOKABLE bool acceptAll();
    Q_INVOKABLE bool rejectAll();
signals: void changed();
private:
    bool current() const;
    bool decide(const QString &id,bool accept);
    bool applyWhole(bool below);
    void record(const QVariantMap &change,const QString &status);
    void clearSession();
    QPointer<MarkdownDocument> m_document;
    MarkdownStream m_stream;
    QVariantList m_changes,m_history;
    QSet<QString> m_accepted;
    QString m_token,m_proposed,m_documentId,m_mode;
    int m_start=0,m_end=0,m_baseRevision=-1;
    bool m_stale=false,m_running=false,m_applying=false,m_partial=false;
};
