#pragma once

#include <QObject>
#include <QVariantList>
#include <QVariantMap>
#include <QString>
#include <QQmlEngine>
#include <QtQmlIntegration/qqmlintegration.h>
#include "core/EditTransaction.h"
#include "editor/RichTextProjection.h"
#include "editor/DocumentSearch.h"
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

    Q_INVOKABLE int setSearch(const QString &query);
    Q_INVOKABLE int findMatch(int from, bool previous) const { return m_search.find(from,previous); }
    Q_INVOKABLE int replaceMatches(int at, const QString &value, int anchor, int cursor);
    void setRules(const QVariantList &rules);
    Q_INVOKABLE void resetContent(const QString &id, const QString &text);
    Q_INVOKABLE bool replace(int start, int end, const QString &text);
    Q_INVOKABLE bool undo();
    Q_INVOKABLE bool redo();
    Q_INVOKABLE QVariantList nodesByType(const QString &type) const;
    Q_INVOKABLE QVariantMap nodeById(const QString &id) const;
    Q_INVOKABLE QVariantMap nodeAt(int position, const QString &type = {}) const;
    Q_INVOKABLE bool moveNode(const QString &id, const QString &targetId, bool before);
    Q_INVOKABLE bool replaceNodeContent(const QString &id, const QString &text);
    Q_INVOKABLE QVariantMap structureSnapshot() const;
    Q_INVOKABLE bool restoreStructure(const QVariantMap &snapshot);
    Q_INVOKABLE int utf16ToUtf8(int position) const;
    Q_INVOKABLE int utf8ToUtf16(int position) const;
    Q_INVOKABLE int visualToSource(int position) const;
    Q_INVOKABLE int selectionLimit(int left, int right) const {
        return m_projection.map.source(right, left == right);
    }
    Q_INVOKABLE int sourceToVisual(int position) const;
    Q_INVOKABLE int paragraphEnd(int source) const { return m_projection.blockAt(source).end; }
    Q_INVOKABLE void setDecorations(const QVariantMap &gaps, const QVariantList &ranges);
    Q_INVOKABLE QString markdownToRichText(const QString &source) const;
    Q_INVOKABLE QString markdownToPlainText(const QString &source) const;
    Q_INVOKABLE QString toMarkdown() const;
    Q_INVOKABLE QVariantList formatRanges() const;
    Q_INVOKABLE bool attachTextDocument(QObject *textDocumentObject);
    Q_INVOKABLE bool applyLiveEdit(int visualStart, int visualEnd, const QString &insertedText);
    Q_INVOKABLE void setLiveProjection(bool enabled);
    Q_INVOKABLE void syncCursor(int anchor, int cursor, bool focused, bool live);
    Q_INVOKABLE void selectSource(int anchor, int cursor);

    const RichTextProjection &projection() const { return m_projection; }
    bool transact(int start, int end, const QString &text, SourceSelection before, SourceSelection after);
    bool transactMany(const QVector<SourceChange> &changes, SourceSelection before, SourceSelection after);
    Q_INVOKABLE QString displayText() const { return m_projection.text; }
    Q_INVOKABLE QString formatContext(int pos) const { return m_projection.context(pos); }
    Q_INVOKABLE void setComposing(bool active);
signals:
    void projectionChanged();
    void selectionRequested(int anchor, int cursor);
    void changed();
    void edited();
    void reset();
    void patched(int start, const QString &removed, const QString &inserted,
                 int moveTo, int historyId, bool undo);
    void historyChanged();

private:
    using Edit = EditTransaction;
    void rebuildNodes(int cursor = -1);
    void updateProjection(SourceSelection selection, bool focused, bool live, bool select = false);
    int m_activeSource = -1;
    RichTextProjection m_projection;
    DocumentSearch m_search;
    QVariantMap m_paragraphGaps;
    QVariantList m_annotationRanges;
    bool m_composing = false;
    bool m_nativeEditing = false;
    void restoreSelection(SourceSelection selection);
    void applyRichTextProjection();
    void nativeChange(int position, int removed, int added);
    QString m_markdown;
    QString m_documentId;
    QVariantList m_rules;
    QVariantList m_nodes;
    QHash<QString,int> m_nodeIndex;
    QVector<int> m_nodeStarts;
    QVector<QVector<Edit>> m_history;
    int m_historyIndex = 0;
    int m_revision = 0;
    int m_nextHistoryId = 1;
    QVariantMap m_stableIds;
    QVector<QVariantMap> m_idHistory;
    bool commitGroup(const QVector<Edit> &edits);
    QPointer<QQuickTextDocument> m_attachedTextDocument;
    bool m_projecting = false;
    bool m_liveProjection = true;
    int m_pendingCursor = -1;
};
