#include "MarkdownDocument.h"

#include "core/TextBoundary.h"
#include <QScopedValueRollback>
#include <QTimer>
#include "parser/NodeParser.h"
#include "parser/NodeIdentity.h"
#include <QCryptographicHash>

static QString fingerprint(const QString &text)
{
    return QString::fromLatin1(QCryptographicHash::hash(text.toUtf8(),QCryptographicHash::Sha256).toHex());
}
#include <QTextDocument>
#include <QTextCursor>
#include <QTextCharFormat>
#include <QTextBlock>
#include <QTextFragment>
#include <QQuickTextDocument>
#include <algorithm>

MarkdownDocument::MarkdownDocument(QObject *parent) : QObject(parent) { rebuildNodes(); }

void MarkdownDocument::setRules(const QVariantList &rules)
{
    if (m_rules == rules) return;
    m_rules = rules;
    rebuildNodes();
    if (m_attachedTextDocument) applyRichTextProjection();
    emit changed();
}

void MarkdownDocument::resetContent(const QString &id, const QString &text)
{
    m_pendingCursor = -1;
    m_activeSource = -1;
    m_documentId = id;
    m_markdown = text;
    m_history.clear();
    m_stableIds.clear();
    m_idHistory.clear();
    m_historyIndex = 0;
    ++m_revision;
    rebuildNodes();
    if (m_attachedTextDocument) applyRichTextProjection();
    emit reset();
    emit changed();
    emit historyChanged();
}

bool MarkdownDocument::replace(int start, int end, const QString &text)
{
    return transact(start, end, text, {start, end}, {start + int(text.size()), start + int(text.size())});
}

bool MarkdownDocument::transact(int start, int end, const QString &text,
                                SourceSelection before, SourceSelection after)
{
    return transactMany({{start, end, text}}, before, after);
}

// Ranges refer to the original document. Apply right-to-left so that each
// patch keeps its own anchor history without shifting unprocessed offsets.
bool MarkdownDocument::transactMany(const QVector<SourceChange> &changes,
                                    SourceSelection before, SourceSelection after)
{
    if (changes.isEmpty()) return false;
    QVector<Edit> edits;
    int limit = m_markdown.size();
    QTextBoundaryFinder boundaries(QTextBoundaryFinder::Grapheme, m_markdown);
    auto valid = [&](int pos) {
        if (pos == 0 || pos == m_markdown.size()) return true;
        boundaries.setPosition(pos);
        return boundaries.isAtBoundary();
    };
    for (auto it = changes.crbegin(); it != changes.crend(); ++it) {
        if (it->start < 0 || it->end < it->start || it->end > limit
            || !valid(it->start) || !valid(it->end)) return false;
        limit = it->start;
        const QString removed = m_markdown.mid(it->start, it->end - it->start);
        if (removed != it->text)
            edits.append({it->start, removed, it->text, -1, m_nextHistoryId++, before, after});
    }
    if (edits.isEmpty()) return true;
    return commitGroup(edits);
}

bool MarkdownDocument::commitGroup(const QVector<Edit> &edits)
{
    if (!m_nativeEditing) m_pendingCursor = -1;
    m_idHistory.resize(m_historyIndex+1);
    m_idHistory[m_historyIndex] = m_stableIds;
    m_history.resize(m_historyIndex);
    m_history.push_back(edits);
    return redo();
}

bool MarkdownDocument::undo()
{
    if (!canUndo()) return false;
    const auto edits = m_history.at(--m_historyIndex);
    for (auto it = edits.crbegin(); it != edits.crend(); ++it) {
        if (it->moveTo >= 0) m_markdown.remove(it->moveTo, it->removed.size());
        m_markdown.replace(it->start, it->inserted.size(), it->removed);
    }
    ++m_revision;
    m_stableIds = m_idHistory[m_historyIndex];
    rebuildNodes(edits.first().before.cursor);
    if (m_attachedTextDocument) applyRichTextProjection();
    for (auto it = edits.crbegin(); it != edits.crend(); ++it) {
        if (it->moveTo >= 0) emit patched(it->moveTo, it->removed, {}, it->start, it->id, true);
        else emit patched(it->start, it->inserted, it->removed, -1, it->id, true);
    }
    restoreSelection(edits.first().before);
    emit changed(); emit edited(); emit historyChanged();
    return true;
}

bool MarkdownDocument::redo()
{
    if (!canRedo()) return false;
    const auto edits = m_history.at(m_historyIndex++);
    for (const auto &e : edits) {
        m_markdown.replace(e.start, e.removed.size(), e.inserted);
        if (e.moveTo >= 0) m_markdown.insert(e.moveTo, e.removed);
    }
    ++m_revision;
    m_stableIds = m_historyIndex < m_idHistory.size() ? m_idHistory[m_historyIndex]
                                                       : shiftNodeIds(m_stableIds,edits);
    rebuildNodes(edits.first().after.cursor);
    if (m_idHistory.size() == m_historyIndex) m_idHistory.append(m_stableIds);
    if (m_attachedTextDocument) applyRichTextProjection();
    for (const auto &e : edits)
        emit patched(e.start, e.removed, e.inserted, e.moveTo, e.id, false);
    emit changed();
    restoreSelection(edits.first().after);
    emit edited(); emit historyChanged();
    return true;
}

QVariantList MarkdownDocument::nodesByType(const QString &type) const
{
    QVariantList out;
    for (const auto &v : m_nodes) if (type.isEmpty() || v.toMap().value("type").toString() == type) out << v;
    return out;
}

QVariantMap MarkdownDocument::nodeById(const QString &id) const
{
    const int index = m_nodeIndex.value(id,-1);
    return index < 0 ? QVariantMap{} : m_nodes.at(index).toMap();
}

QVariantMap MarkdownDocument::nodeAt(int position, const QString &type) const
{
    const auto it = std::upper_bound(m_nodeStarts.cbegin(),m_nodeStarts.cend(),position);
    int index = int(it-m_nodeStarts.cbegin())-1;
    QVariantMap best;
    int length=std::numeric_limits<int>::max();
    while (index>=0) {
        const auto n=m_nodes.at(index).toMap();
        const int end=n["end"].toInt();
        const int size=end-m_nodeStarts.at(index);
        if (end>position && size<=length && (type.isEmpty() || n["type"]==type)) {
            best=n;
            length=size;
        }
        index=m_nodeIndex.value(n["parentId"].toString(),-1);
    }
    return best;
}

bool MarkdownDocument::moveNode(const QString &id, const QString &targetId, bool before)
{
    const auto a = nodeById(id), b = nodeById(targetId);
    if (a.isEmpty() || b.isEmpty() || id == targetId || a["parentId"] != b["parentId"]
        || a["kind"] != "section" || b["kind"] != "section" || a["level"] != b["level"]) return false;
    const int from = a["start"].toInt(), end = a["end"].toInt();
    int target = b[before ? "start" : "end"].toInt();
    if (target == from || target == end) return true;
    if (target>from && target<end) return false;
    QVector<Edit> edits;
    const QString nl = m_markdown.contains("\r\n") ? "\r\n" : "\n";
    QString chunk = m_markdown.mid(from,end-from);
    const int size = m_markdown.size();
    const bool pad = (target == size || end == size) && !m_markdown.endsWith('\n');
    if (pad) {
        edits.append({size,{},nl,-1,m_nextHistoryId++});
        if (end == size) chunk += nl;
        if (target == size) target += nl.size();
    }
    if (target>from) target -= chunk.size();
    edits.append({from,chunk,{},target,m_nextHistoryId++});
    if (pad) edits.append({size,nl,{},-1,m_nextHistoryId++});
    return commitGroup(edits);
}

bool MarkdownDocument::replaceNodeContent(const QString &id, const QString &text)
{
    const auto node = nodeById(id);
    if (node.isEmpty()) return false;
    const int start = node["contentStart"].toInt(), end = node["contentEnd"].toInt();
    QString value = text;
    const auto kind = node["kind"].toString();
    if ((kind == "section" || kind == "container" || kind == "code") && !value.isEmpty()) {
        const QString nl = m_markdown.contains("\r\n") ? "\r\n" : "\n";
        if (start == node["headerEnd"].toInt()) value.prepend(nl);
        if (end < m_markdown.size() && !value.endsWith('\n')) value += nl;
    }
    return replace(start,end,value);
}

QVariantMap MarkdownDocument::structureSnapshot() const
{
    return {{"documentId",m_documentId},{"ids",m_stableIds},{"fingerprint",fingerprint(m_markdown)}};
}

bool MarkdownDocument::restoreStructure(const QVariantMap &s)
{
    if (s.value("documentId").toString()!=m_documentId || s.value("fingerprint")!=fingerprint(m_markdown))
        return false;
    const auto ids = s.value("ids").toMap();
    if (ids.keys() != m_stableIds.keys()) return false;
    QSet<QString> unique;
    for (auto it=ids.cbegin(); it!=ids.cend(); ++it) {
        if (it.value().toString().isEmpty() || unique.contains(it.value().toString())) return false;
        unique.insert(it.value().toString());
    }
    m_stableIds=ids;
    rebuildNodes();
    if (m_historyIndex < m_idHistory.size()) m_idHistory[m_historyIndex] = m_stableIds;
    applyRichTextProjection();
    emit changed();
    return true;
}

QString MarkdownDocument::markdownToRichText(const QString &source) const
{
    QTextDocument document;
    document.setMarkdown(source);
    return document.toHtml();
}

QString MarkdownDocument::markdownToPlainText(const QString &source) const
{
    QTextDocument document;
    document.setMarkdown(source);
    return document.toPlainText();
}

QString MarkdownDocument::toMarkdown() const
{
    return m_markdown;
}

QVariantList MarkdownDocument::formatRanges() const
{
    QVariantList ranges;
    for (const auto &r : m_projection.spans) {
        const QString type = r.marker == "![" ? "image" : !r.href.isEmpty() ? "link" : r.marker == "~~" ? "strike"
                           : r.marker.startsWith('`') ? "code" : r.marker.size() >= 2 ? "strong" : "italic";
        ranges << QVariantMap{{"type",type},{"start",r.content},{"end",r.limit}};
    }
    return ranges;
}

int MarkdownDocument::utf16ToUtf8(int position) const { return m_markdown.left(qBound(0,position,m_markdown.size())).toUtf8().size(); }
int MarkdownDocument::utf8ToUtf16(int position) const
{
    const QByteArray bytes=m_markdown.toUtf8().left(qMax(0,position));
    return QString::fromUtf8(bytes).size();
}

void MarkdownDocument::restoreSelection(SourceSelection s)
{
    if (s.cursor >= 0 && !m_nativeEditing && !m_composing)
        emit selectionRequested(sourceToVisual(s.anchor), sourceToVisual(s.cursor));
}

void MarkdownDocument::applyRichTextProjection()
{
    if (m_projecting || m_nativeEditing || m_composing || !m_attachedTextDocument) return;
    auto *doc = m_attachedTextDocument->textDocument();
    if (!doc) return;
    QScopedValueRollback guard(m_projecting, true);
    m_projection.paint(doc, m_paragraphGaps, m_annotationRanges, m_search);
}

int MarkdownDocument::setSearch(const QString &query)
{
    if (m_search.query != query) {
        m_search.query = query;
        m_search.refresh(m_markdown);
        applyRichTextProjection();
    }
    return m_search.offsets.size();
}

int MarkdownDocument::replaceMatches(int at, const QString &value, int anchor, int cursor)
{
    const auto edits = m_search.replacements(value,at);
    if (edits.isEmpty() || m_composing) return 0;
    const int pos = edits.first().start + value.size();
    return transactMany(edits,{anchor,cursor},{pos,pos}) ? edits.size() : 0;
}

void MarkdownDocument::setDecorations(const QVariantMap &gaps, const QVariantList &ranges)
{
    if (gaps == m_paragraphGaps && ranges == m_annotationRanges) return;
    m_paragraphGaps = gaps;
    m_annotationRanges = ranges;
    applyRichTextProjection();
    emit projectionChanged();
}

void MarkdownDocument::setComposing(bool active)
{
    m_composing = active;
    if (!active && m_pendingCursor < 0) applyRichTextProjection();
}

// Native IME commits, accessibility edits and platform paste can bypass Keys.
// Never reformat QTextDocument inside its own contentsChange notification.
void MarkdownDocument::nativeChange(int pos, int removed, int added)
{
    if (m_projecting || !m_attachedTextDocument || (!removed && !added)) return;
    auto *doc = m_attachedTextDocument->textDocument();
    const QString current = doc->toPlainText();
    if (current == m_projection.text) return;
    if (m_pendingCursor < 0) {
        QTimer::singleShot(0, this, [this] {
            const int p = std::exchange(m_pendingCursor, -1);
            if (p < 0 || !m_attachedTextDocument) return;
            applyRichTextProjection();
            restoreSelection({p,p});
        });
    }
    QScopedValueRollback guard(m_nativeEditing, true);
    // IME commits can report a whole formatted run, including unchanged
    // closing delimiters. Restore the cursor after the actual inserted text.
    const auto &old = m_projection.text;
    int end = qMin(pos + removed, int(old.size()));
    int limit = qMin(pos + added, int(current.size()));
    while (end > pos && limit > pos && old[end-1] == current[limit-1]) { --end; --limit; }
    while (pos < end && pos < limit && old[pos] == current[pos]) ++pos;
    while (pos > 0 && !TextBoundary::valid(old,pos)) --pos;
    while (end < old.size() && !TextBoundary::valid(old,end)) { ++end; ++limit; }
    const QString input = current.mid(pos, limit-pos);
    auto [a, b] = m_projection.selection(pos, end, input.isEmpty());
    int offset;
    const auto value = m_projection.replacement(m_markdown,pos,end,input,offset);
    m_pendingCursor = a;
    if (transact(a, b, value, {a, b}, {a + offset, a + offset}))
        m_pendingCursor += offset;
}

bool MarkdownDocument::attachTextDocument(QObject *object)
{
    auto *quick = qobject_cast<QQuickTextDocument *>(object);
    if (!quick || !quick->textDocument()) return false;
    if (m_attachedTextDocument)
        disconnect(m_attachedTextDocument->textDocument(), nullptr, this, nullptr);
    m_attachedTextDocument = quick;
    quick->textDocument()->setUndoRedoEnabled(false);
    connect(quick->textDocument(), &QTextDocument::contentsChange, this, &MarkdownDocument::nativeChange);
    applyRichTextProjection();
    return true;
}

bool MarkdownDocument::applyLiveEdit(int start, int end, const QString &text)
{
    if (start < 0 || end < start || end > m_projection.text.size()) return false;
    const auto [a,b] = m_projection.selection(start, end, text.isEmpty());
    int offset;
    const auto value = m_projection.replacement(m_markdown,start,end,text,offset);
    return transact(a,b,value,{a,b},{a+offset,a+offset});
}

void MarkdownDocument::setLiveProjection(bool enabled)
{
    if (enabled == m_liveProjection) return;
    m_liveProjection = enabled;
    m_activeSource = -1;
    m_projection.build(m_markdown, m_nodes, !enabled);
    applyRichTextProjection();
    emit projectionChanged();
}

void MarkdownDocument::syncCursor(int anchor, int cursor, bool focused, bool live)
{
    // Resolve both ends against the old projection, including reverse selections.
    const auto &map = m_projection.map;
    updateProjection({map.source(anchor, anchor <= cursor), map.source(cursor, cursor <= anchor)},
                     focused, live);
}

void MarkdownDocument::selectSource(int anchor, int cursor)
{
    updateProjection({anchor, cursor}, true, m_liveProjection, true);
}

void MarkdownDocument::updateProjection(SourceSelection selection, bool focused, bool live, bool select)
{
    if (m_composing || m_nativeEditing || m_projecting || m_pendingCursor >= 0) return;
    const int next = focused && live ? m_projection.blockAt(selection.cursor).start : -1;
    if (live == m_liveProjection && next == m_activeSource) {
        if (select) restoreSelection(selection);
        return;
    }
    m_activeSource = next;
    m_liveProjection = live;
    m_projection.build(m_markdown, m_nodes, !live, next);
    applyRichTextProjection();
    restoreSelection(selection);
    emit projectionChanged();
}

int MarkdownDocument::sourceToVisual(int p) const { return m_projection.map.visual(p); }
int MarkdownDocument::visualToSource(int p) const { return m_projection.map.source(p); }

void MarkdownDocument::rebuildNodes(int cursor)
{
    m_search.refresh(m_markdown);
    m_nodes = parseNodes(m_markdown, m_rules, m_stableIds);
    m_nodeIndex.clear();
    m_nodeIndex.reserve(m_nodes.size());
    m_nodeStarts.resizeForOverwrite(m_nodes.size());
    for (int i=0;i<m_nodes.size();++i) {
        const auto n=m_nodes.at(i).toMap();
        m_nodeIndex.insert(n["id"].toString(),i);
        m_nodeStarts[i]=n["start"].toInt();
    }
    if (m_activeSource >= 0 && cursor >= 0) m_activeSource = cursor;
    m_projection.build(m_markdown, m_nodes, !m_liveProjection, m_activeSource);
    if (m_activeSource >= 0) m_activeSource = m_projection.blockAt(m_activeSource).start;
}
