#pragma once

#include <QObject>
#include <QVariantList>
#include <QString>
#include <QQmlEngine>
#include "MarkdownDocument.h"
class MarkdownRevision : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    Q_PROPERTY(MarkdownDocument *document READ document WRITE setDocument NOTIFY changed)
    Q_PROPERTY(QVariantList changes READ changes NOTIFY changed)
    Q_PROPERTY(bool stale READ stale NOTIFY changed)
    Q_PROPERTY(bool running READ running NOTIFY changed)
    Q_PROPERTY(QString proposedMarkdown READ proposedMarkdown NOTIFY changed)
public:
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
    void buildChanges();
    MarkdownDocument *m_document=nullptr;
    QVariantList m_changes;
    QString m_token,m_proposed,m_baseText,m_documentId;
    int m_start=0,m_end=0,m_baseRevision=-1;
    bool m_stale=false,m_running=false;
};
