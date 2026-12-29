#include "MarkdownDocument.h"

#include <QRegularExpression>
#include <QUuid>
#include <QTextDocument>
#include <QTextCursor>
#include <QTextCharFormat>
#include <QQuickTextDocument>
#include <algorithm>

MarkdownDocument::MarkdownDocument(QObject *parent) : QObject(parent) {}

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
    m_documentId = id;
    m_markdown = text;
    m_history.clear();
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
    if (start < 0 || end < start || end > m_markdown.size()) return false;
    if ((start > 0 && start < m_markdown.size() && m_markdown.at(start).isLowSurrogate()) ||
        (end > 0 && end < m_markdown.size() && m_markdown.at(end).isLowSurrogate())) return false;
    const QString removed = m_markdown.mid(start, end - start);
    if (removed == text) return true;
    m_history.resize(m_historyIndex);
    Edit edit{start, removed, text, -1, m_nextHistoryId++};
    m_markdown.replace(start, end - start, text);
    m_history.push_back(edit);
    m_historyIndex = m_history.size();
    ++m_revision;
    rebuildNodes();
    if (m_attachedTextDocument) applyRichTextProjection();
    emit patched(start, removed, text, -1, edit.id, false);
    emit changed();
    emit edited();
    emit historyChanged();
    return true;
}

bool MarkdownDocument::undo()
{
    if (!canUndo()) return false;
    const Edit e = m_history.at(--m_historyIndex);
    m_markdown.replace(e.start, e.inserted.size(), e.removed);
    ++m_revision;
    rebuildNodes();
    if (m_attachedTextDocument) applyRichTextProjection();
    emit patched(e.start, e.inserted, e.removed, -1, e.id, true);
    emit changed(); emit edited(); emit historyChanged();
    return true;
}

bool MarkdownDocument::redo()
{
    if (!canRedo()) return false;
    const Edit e = m_history.at(m_historyIndex++);
    m_markdown.replace(e.start, e.removed.size(), e.inserted);
    ++m_revision;
    rebuildNodes();
    if (m_attachedTextDocument) applyRichTextProjection();
    emit patched(e.start, e.removed, e.inserted, -1, e.id, false);
    emit changed(); emit edited(); emit historyChanged();
    return true;
}

QVariantList MarkdownDocument::nodesByType(const QString &type) const
{
    QVariantList out;
    for (const auto &v : m_nodes) if (type.isEmpty() || v.toMap().value("type").toString() == type) out << v;
    return out;
}

QVariantMap MarkdownDocument::nodeAt(int position, const QString &type) const
{
    QVariantMap best;
    for (const auto &v : m_nodes) {
        const auto n = v.toMap();
        if ((!type.isEmpty() && n.value("type").toString() != type) || position < n.value("start").toInt() || position >= n.value("end").toInt()) continue;
        if (best.isEmpty() || n.value("end").toInt() - n.value("start").toInt() < best.value("end").toInt() - best.value("start").toInt()) best = n;
    }
    return best;
}

bool MarkdownDocument::moveNode(const QString &id, const QString &targetId, bool before)
{
    QVariantMap a, b;
    for (auto v : m_nodes) { auto n=v.toMap(); if(n.value("id")==id)a=n; if(n.value("id")==targetId)b=n; }
    if (a.isEmpty() || b.isEmpty() || a == b) return false;
    const int from=a.value("start").toInt(), length=a.value("end").toInt()-from;
    const QString chunk=m_markdown.mid(from,length);
    QString remaining=m_markdown; remaining.remove(from,length);
    int target=b.value(before?"start":"end").toInt(); if(target>from) target-=length;
    if(target<0 || target>remaining.size()) return false;
    remaining.insert(target,chunk);
    if(remaining==m_markdown) return true;
    m_history.resize(m_historyIndex);
    Edit e{from,chunk,{},target,m_nextHistoryId++};
    m_markdown=remaining; m_history.push_back(e); m_historyIndex=m_history.size(); ++m_revision;
    rebuildNodes(); emit patched(from,chunk,{},target,e.id,false); emit changed(); emit edited(); emit historyChanged(); return true;
}

bool MarkdownDocument::replaceNodeContent(const QString &id, const QString &text)
{
    for (const auto &v : m_nodes) { const auto n=v.toMap(); if(n.value("id").toString()==id) return replace(n.value("contentStart").toInt(),n.value("contentEnd").toInt(),text); }
    return false;
}

QVariantMap MarkdownDocument::structureSnapshot() const { return {{"documentId",m_documentId},{"ids",m_stableIds}}; }
bool MarkdownDocument::restoreStructure(const QVariantMap &s)
{
    if (s.value("documentId").toString()!=m_documentId) return false;
    m_stableIds=s.value("ids").toMap(); rebuildNodes(); emit changed(); return true;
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
    QTextDocument parsed;
    parsed.setMarkdown(m_markdown);
    for (QTextBlock block = parsed.begin(); block.isValid(); block = block.next()) {
        for (auto it = block.begin(); !it.atEnd(); ++it) {
            const QTextFragment fragment = it.fragment();
            if (!fragment.isValid()) continue;
            const QTextCharFormat format = fragment.charFormat();
            const QString type = format.isAnchor() ? QStringLiteral("link")
                : format.fontItalic() ? QStringLiteral("italic")
                : format.fontWeight() >= QFont::Bold ? QStringLiteral("strong")
                : format.fontStrikeOut() ? QStringLiteral("strike") : QString();
            if (type.isEmpty()) continue;
            const QString visible = fragment.text();
            const int sourceStart = m_markdown.indexOf(visible);
            if (sourceStart < 0) continue;
            ranges << QVariantMap{{"type", type}, {"start", sourceStart}, {"end", sourceStart + visible.size()}};
        }
    }
    return ranges;
}

int MarkdownDocument::utf16ToUtf8(int position) const { return m_markdown.left(qBound(0,position,m_markdown.size())).toUtf8().size(); }
int MarkdownDocument::utf8ToUtf16(int position) const
{
    const QByteArray bytes=m_markdown.toUtf8().left(qMax(0,position));
    return QString::fromUtf8(bytes).size();
}

int MarkdownDocument::sourceToVisual(int position) const
{
    position = qBound(0, position, m_markdown.size());
    int hidden = 0;
    for (const auto &v : m_nodes) {
        const auto n = v.toMap();
        if (n.value("kind").toString() == "section") {
            const int start = n.value("start").toInt();
            const int contentStart = n.value("contentStart").toInt();
            const int length = contentStart - start;
            if (position >= start && position < contentStart) return qMax(0, start - hidden);
            if (position >= contentStart) hidden += length;
        } else if (n.value("kind").toString() == "inline") {
            const int a = n.value("start").toInt();
            const int b = n.value("end").toInt();
            const int ca = n.value("contentStart").toInt();
            const int cb = n.value("contentEnd").toInt();
            if (position >= b) hidden += (ca - a) + (b - cb);
            else if (position > a && position < ca) return a - hidden;
            else if (position > cb && position < b) return cb - hidden;
            else if (position >= ca && position <= cb) hidden += ca - a;
        }
    }
    return qMax(0, position - hidden);
}

int MarkdownDocument::visualToSource(int position) const
{
    position = qMax(0, position);
    int previous = 0;
    for (int source = 0; source <= m_markdown.size(); ++source) {
        const int visual = sourceToVisual(source);
        if (visual > position) return previous;
        previous = source;
    }
    return previous;
}

void MarkdownDocument::rebuildNodes()
{
    m_nodes.clear();
    struct Rule { QString name, marker, closing, kind; int level; };
    QVector<Rule> rules;
    for (const auto &v:m_rules) { auto m=v.toMap(); const QString marker=m.value("marker").toString(); if(marker.isEmpty())continue; rules.push_back({m.value("name").toString(),marker,m.value("closing",marker).toString(),m.value("kind",QStringLiteral("section")).toString(),qMax(1,m.value("level",1).toInt())}); }
    std::sort(rules.begin(),rules.end(),[](const Rule&a,const Rule&b){return a.level<b.level;});
    const auto lines=m_markdown.split(QLatin1Char('\n'));
    QVector<int> starts; starts.reserve(lines.size()); int pos=0; for(const auto &line:lines){starts<<pos;pos+=line.size()+1;}
    bool fence=false; QString fenceMarker;
    struct Open { Rule rule; int line; QString title; };
    QVector<Open> open;
    auto addSection=[&](const Open &o,int end){
        const int start=starts[o.line]; const int headerEnd=start+lines[o.line].size();
        const int contentStart=qMin(headerEnd+1,m_markdown.size());
        const QString key=o.rule.name+QLatin1Char(':')+o.title+QLatin1Char(':')+QString::number(start);
        QString stable=m_stableIds.value(key).toString(); if(stable.isEmpty()) stable=QUuid::createUuid().toString(QUuid::WithoutBraces);
        QVariantMap n{{"id",stable},{"type",o.rule.name},{"kind",o.rule.kind},{"level",o.rule.level},{"title",o.title},{"ordinal",0},{"start",start},{"end",end},{"headerEnd",headerEnd},{"contentStart",contentStart},{"contentEnd",end},{"parentId",QString()}};
        m_stableIds.insert(key,stable); m_nodes<<n;
    };
    for(int li=0;li<lines.size();++li){
        const QString line=lines[li]; const QString trimmed=line.trimmed();
        if(trimmed.startsWith("```")||trimmed.startsWith("~~~")){const QString marker=trimmed.left(3); if(!fence){fence=true;fenceMarker=marker;}else if(marker==fenceMarker){fence=false;fenceMarker.clear();} continue;}
        if(fence) continue;
        int found=-1; Rule matched{}; QString title;
        for(int ri=0;ri<rules.size();++ri){const auto&r=rules[ri]; if(line.startsWith(r.marker) && (line.size()==r.marker.size() || line.at(r.marker.size()).isSpace())){found=ri;matched=r;title=line.mid(r.marker.size()).trimmed();break;}}
        if(found<0) continue;
        if(matched.kind=="inline"){
            int cursor=0; while((cursor=line.indexOf(matched.marker,cursor))>=0){int close=line.indexOf(matched.closing,cursor+matched.marker.size());if(close<0)break; m_nodes<<QVariantMap{{"id",QUuid::createUuid().toString(QUuid::WithoutBraces)},{"type",matched.name},{"kind","inline"},{"level",matched.level},{"title",QString()},{"ordinal",0},{"start",starts[li]+cursor},{"end",starts[li]+close+matched.closing.size()},{"headerEnd",starts[li]+cursor+matched.marker.size()},{"contentStart",starts[li]+cursor+matched.marker.size()},{"contentEnd",starts[li]+close},{"parentId",QString()}};cursor=close+matched.closing.size();} continue;
        }
        if(matched.kind!="section" && matched.kind!="separator" && matched.kind!="line") continue;
        while(!open.isEmpty() && open.constLast().rule.level>=matched.level){addSection(open.takeLast(),starts[li]);}
        if(matched.kind=="separator" || matched.kind=="line"){
            const int start=starts[li], end=start+line.size(); m_nodes<<QVariantMap{{"id",QUuid::createUuid().toString(QUuid::WithoutBraces)},{"type",matched.name},{"kind",matched.kind},{"level",matched.level},{"title",title},{"ordinal",0},{"start",start},{"end",end},{"headerEnd",end},{"contentStart",end},{"contentEnd",end},{"parentId",QString()}};
        } else open<<Open{matched,li,title};
    }
    while(!open.isEmpty()) addSection(open.takeLast(),m_markdown.size());
    QHash<QString,int> ordinal; for(int i=0;i<m_nodes.size();++i){auto n=m_nodes[i].toMap();const auto it=std::find_if(rules.begin(),rules.end(),[&](const Rule&r){return r.name==n.value("type").toString();}); if(it!=rules.end()&&it->kind=="section"){int o=++ordinal[it->name]; n.insert("ordinal",o); m_nodes[i]=n;}}
}
