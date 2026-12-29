#include "RichTextProjector.h"
#include "MarkdownDocument.h"
#include <QTextCursor>
#include <QTextCharFormat>

RichTextProjector::RichTextProjector(QObject *parent) : QObject(parent) {}

void RichTextProjector::setTextDocument(QTextDocument *document)
{
    if (m_textDocument == document) return;
    if (m_textDocument) disconnect(m_textDocument, nullptr, this, nullptr);
    m_textDocument = document;
    emit textDocumentChanged();
    refresh();
}

void RichTextProjector::setDocument(MarkdownDocument *document)
{
    if (m_document == document) return;
    if (m_document) disconnect(m_document, nullptr, this, nullptr);
    m_document = document;
    if (m_document) connect(m_document, &MarkdownDocument::changed, this, &RichTextProjector::refresh);
    emit documentChanged();
    refresh();
}

void RichTextProjector::refresh()
{
    if (!m_document || !m_textDocument) return;
    m_updating = true;
    m_textDocument->setMarkdown(m_document->markdown());
    const QVariantList formats = m_document->formatRanges();
    for (const auto &value : formats) {
        const QVariantMap range = value.toMap();
        QTextCursor cursor(m_textDocument);
        cursor.setPosition(range.value("start").toInt());
        cursor.setPosition(range.value("end").toInt(), QTextCursor::KeepAnchor);
        QTextCharFormat format;
        const QString type = range.value("type").toString();
        if (type == "strong") format.setFontWeight(QFont::Bold);
        else if (type == "italic") format.setFontItalic(true);
        else if (type == "strike") format.setFontStrikeOut(true);
        else if (type == "link") format.setAnchor(true);
        cursor.mergeCharFormat(format);
    }
    m_updating = false;
}
