#pragma once

#include <QObject>
#include <QVariantList>
#include <QVariantMap>
#include <QHash>
#include <QPointer>
#include <QTextBoundaryFinder>
#include <QQmlEngine>
#include <QtQmlIntegration/qqmlintegration.h>
#include "MarkdownDocument.h"

class AnnotationModel : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    Q_PROPERTY(MarkdownDocument *document READ document WRITE setDocument NOTIFY documentChanged)
    Q_PROPERTY(QVariantList threads READ threads NOTIFY changed)
public:
    explicit AnnotationModel(QObject *parent = nullptr);
    MarkdownDocument *document() const { return m_document; }
    void setDocument(MarkdownDocument *document);
    QVariantList threads() const { return m_threads; }
    Q_INVOKABLE QVariantMap anchorRange(int start, int end) const;
    Q_INVOKABLE QString add(int start, int end, const QString &content, const QString &author = {}, const QString &authorType = "user");
    Q_INVOKABLE bool reply(const QString &id, const QString &content, const QString &author = {}, const QString &authorType = "user");
    Q_INVOKABLE bool setMode(const QString &id, const QString &mode);
    Q_INVOKABLE bool resolve(const QString &id, bool resolved, const QString &author = {});
    Q_INVOKABLE bool remove(const QString &id);
    Q_INVOKABLE bool removeEntry(const QString &id, const QString &entryId);
    Q_INVOKABLE bool reanchor(const QString &id, int start, int end);
    Q_INVOKABLE QVariantMap snapshot() const;
    Q_INVOKABLE bool restore(const QVariantMap &snapshot);
signals:
    void documentChanged();
    void changed();
private:
    int indexOf(const QString &id) const;
    void onPatch(int start, const QString &removed, const QString &inserted, int moveTo, int historyId, bool undo);
    bool relocate(QVariantMap &thread, const QString &text, QTextBoundaryFinder &bounds, bool exact = false) const;
    void refreshAnchor(QVariantMap &thread, QTextBoundaryFinder &bounds) const;
    void refreshThreads();
    QPointer<MarkdownDocument> m_document;
    QVariantList m_threads;
    QString m_documentId;
    QHash<int, QHash<QString, QVariantMap>> m_previousAnchors;
};
