#pragma once

#include <QObject>
#include <QPointer>
#include <QVariantList>
#include <QTextDocument>
#include <QQmlEngine>

class MarkdownDocument;

class RichTextProjector : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    Q_PROPERTY(QTextDocument *textDocument READ textDocument WRITE setTextDocument NOTIFY textDocumentChanged)
    Q_PROPERTY(MarkdownDocument *document READ document WRITE setDocument NOTIFY documentChanged)
public:
    explicit RichTextProjector(QObject *parent = nullptr);
    QTextDocument *textDocument() const { return m_textDocument; }
    void setTextDocument(QTextDocument *document);
    MarkdownDocument *document() const { return m_document; }
    void setDocument(MarkdownDocument *document);
    Q_INVOKABLE void refresh();
signals:
    void textDocumentChanged();
    void documentChanged();
private:
    QPointer<QTextDocument> m_textDocument;
    MarkdownDocument *m_document = nullptr;
    bool m_updating = false;
};
