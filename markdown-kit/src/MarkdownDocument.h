#pragma once

#include <QObject>
#include <QVariantList>
#include <QVariantMap>
#include <QString>
#include <QQmlEngine>
#include <QPointer>
#include <QQuickTextDocument>

class MarkdownDocument : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    Q_PROPERTY(QString markdown READ markdown NOTIFY changed)
    Q_PROPERTY(QString documentId READ documentId NOTIFY changed)
    Q_PROPERTY(int revision READ revision NOTIFY changed)
    Q_PROPERTY(QVariantList rules READ rules WRITE setRules NOTIFY changed)
    Q_PROPERTY(QVariantList nodes READ nodes NOTIFY changed)
    Q_PROPERTY(bool canUndo READ canUndo NOTIFY historyChanged)
    Q_PROPERTY(bool canRedo READ canRedo NOTIFY historyChanged)
public:
    explicit MarkdownDocument(QObject *parent = nullptr);
    QString markdown() const { return m_markdown; }
    QString documentId() const { return m_documentId; }
    int revision() const { return m_revision; }
    QVariantList rules() const { return m_rules; }
    QVariantList nodes() const { return m_nodes; }
    bool canUndo() const { return m_historyIndex > 0; }
    bool canRedo() const { return m_historyIndex < m_history.size(); }

    void setRules(const QVariantList &rules);
    Q_INVOKABLE void resetContent(const QString &id, const QString &text);
    Q_INVOKABLE bool replace(int start, int end, const QString &text);
    Q_INVOKABLE bool undo();
    Q_INVOKABLE bool redo();
    Q_INVOKABLE QVariantList nodesByType(const QString &type) const;
    Q_INVOKABLE QVariantMap nodeAt(int position, const QString &type = {}) const;
    Q_INVOKABLE bool moveNode(const QString &id, const QString &targetId, bool before);
    Q_INVOKABLE bool replaceNodeContent(const QString &id, const QString &text);
    Q_INVOKABLE QVariantMap structureSnapshot() const;
    Q_INVOKABLE bool restoreStructure(const QVariantMap &snapshot);
    Q_INVOKABLE int utf16ToUtf8(int position) const;
    Q_INVOKABLE int utf8ToUtf16(int position) const;
    Q_INVOKABLE int visualToSource(int position) const;
    Q_INVOKABLE int sourceToVisual(int position) const;
    Q_INVOKABLE QString markdownToRichText(const QString &source) const;
    Q_INVOKABLE QString markdownToPlainText(const QString &source) const;
    Q_INVOKABLE QString toMarkdown() const;
    Q_INVOKABLE QVariantList formatRanges() const;
    Q_INVOKABLE bool attachTextDocument(QObject *textDocumentObject);
    Q_INVOKABLE bool applyLiveEdit(int visualStart, int visualEnd, const QString &insertedText);
    Q_INVOKABLE void setLiveProjection(bool enabled);

signals:
    void changed();
    void edited();
    void reset();
    void patched(int start, const QString &removed, const QString &inserted,
                 int moveTo, int historyId, bool undo);
    void historyChanged();

private:
    struct Edit { int start; QString removed; QString inserted; int moveTo = -1; int id = 0; };
    void rebuildNodes();
    QString projectionSource() const;
    void applyRichTextProjection();
    void syncFromTextDocument();
    QString m_markdown;
    QString m_documentId;
    QVariantList m_rules;
    QVariantList m_nodes;
    QVector<Edit> m_history;
    int m_historyIndex = 0;
    int m_revision = 0;
    int m_nextHistoryId = 1;
    QVariantMap m_stableIds;
    QPointer<QQuickTextDocument> m_attachedTextDocument;
    bool m_projecting = false;
    bool m_liveProjection = false;
    QString m_projectionMarkdown;
};
