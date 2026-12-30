#include "RichTextProjection.h"
#include <QRegularExpression>
#include <QSet>
#include "syntax/BlockSyntax.h"
#include "layout/LocalImage.h"
#include <algorithm>

void RichTextProjection::emitText(const QString &s, int begin, int end)
{
    text += QStringView(s).mid(begin, end - begin);
    map.append(end - begin, end - begin);
}

void RichTextProjection::inlineText(const QString &s, int begin, int end, bool reveal)
{
    int pos = begin;
    QVector<Span> open;
    auto marker = [&](int from, int to) {
        emitText(s,pos,from);
        if (reveal) emitText(s,from,to);
        else map.append(to-from,0);
        pos = to;
    };
    auto close = [&](int until) {
        while (!open.isEmpty() && open.last().limit <= until) {
            const auto r = open.takeLast();
            marker(r.limit,r.end);
        }
    };
    for (auto r : parseInline(s,begin,end)) {
        close(r.start);
        r.revealed = reveal;
        if (r.marker == "![") {
            if (!reveal && LocalImage::url(r.href).isValid()) {
                emitText(s,pos,r.start);
                text += QChar::ObjectReplacementCharacter;
                map.append(r.end-r.start,1);
                pos = r.end;
            } else r.revealed = true;
            spans.append(r);
            continue;
        }
        spans.append(r);
        marker(r.start,r.content);
        open.append(r);
    }
    close(end);
    emitText(s,pos,end);
}

void RichTextProjection::build(const QString &s, const QVariantList &nodes, bool raw, int activeSource)
{
    *this = RichTextProjection{};
    QSet<int> sections;
    for (const auto &node : nodes) {
        const auto n = node.toMap();
        if (raw) continue;
        if (n["kind"] == "section") sections.insert(n["start"].toInt());
        if (n["kind"] == "inline" || n["kind"] == "reference" || n["kind"] == "line"
            || n["kind"] == "separator" || n["kind"] == "container") customRanges.append(n);
    }
    QString fence;
    static const QRegularExpression divider(
        QStringLiteral(R"md(^\|(?:\s*:?-{3,}:?\s*\|)+\s*$)md"));
    for (int start = 0; start <= s.size();) {
        int next = s.indexOf('\n', start);
        if (next < 0) next = s.size();
        const int end = next - (next > start && s[next - 1] == '\r' ? 1 : 0);
        const auto line = QStringView(s).mid(start, end - start);
        Block row{start, start, end, {}};
        row.revealed = !raw && start <= activeSource && activeSource <= next;
        const auto trim = line.trimmed();
        const bool inside = !fence.isEmpty();
        const bool delimiter = !raw && BlockSyntax::fenceLine(line, fence);
        row.code = inside || delimiter;
        row.closingFence = delimiter && inside;
        if (delimiter && !inside) {
            row.openingFence = fence;
            row.language = trim.mid(fence.size()).trimmed().toString().section(' ',0,0);
        }
        const auto prefix = BlockSyntax::prefix(line);
        if (!raw && !row.code) {
            if (line.startsWith('|') && line.endsWith('|') && !line.contains(u"\\|")) {
                const auto following = QStringView(s).mid(qMin(next + 1, int(s.size())));
                const auto length = following.indexOf('\n');
                row.header = divider.matchView(length < 0 ? following : following.left(length)).hasMatch();
                row.table = row.header || (!blocks.isEmpty() && blocks.last().table);
                row.divider = row.table && divider.matchView(line).hasMatch();
            }
            row.section = sections.contains(start);
            if (row.section) {
                int n = 0;
                while (n < line.size() && !line[n].isSpace()) ++n;
                if (n < line.size()) ++n;
                row.prefix = line.left(n).toString();
                row.heading = 3;
            } else {
                row.prefix = prefix.text;
                row.heading = prefix.heading;
            }
            row.content += row.prefix.size();
            QString display;
            if (row.revealed) display = row.prefix;
            else if (!row.prefix.isEmpty() && !row.heading) {
                if (row.prefix.contains('['))
                    display = row.prefix.contains("[ ]") ? QStringLiteral("\u2610 ") : QStringLiteral("\u2611 ");
                else if (row.prefix.startsWith('>')) display = QStringLiteral("\u2502 ");
                else if (!prefix.number.isEmpty()) display = row.prefix.mid(prefix.indent.size());
                else display = QStringLiteral("\u2022 ");
            }
            if (prefix.list && !row.revealed && !row.section) display.prepend(prefix.indent);
            map.append(row.prefix.size(), display.size());
            text += display;
            if (row.table) {
                int cell = start;
                for (int p = start; p < end; ++p) {
                    if (s[p] != '|') continue;
                    inlineText(s, cell, p, row.revealed);
                    text += row.revealed ? QChar('|')
                          : (p == start || p == end-1) ? QChar(0x2502) : QChar('\t');
                    map.append(1,1);
                    cell = p + 1;
                }
            } else inlineText(s, row.content, end, row.revealed);
        } else emitText(s, start, end);
        blocks.append(row);
        if (next == s.size()) break;
        text += '\n';
        map.append(next + 1 - end, 1);
        start = next + 1;
    }
}

const RichTextProjection::Block &RichTextProjection::blockAt(int s) const
{
    auto it = std::upper_bound(blocks.begin(), blocks.end(), s,
        [](int p, const Block &b){ return p < b.start; });
    return it == blocks.begin() ? *it : *std::prev(it);
}

QPair<int,int> RichTextProjection::selection(int a, int b, bool deleting) const
{
    int start = map.source(a), end = map.source(b, false);
    if (a == b) return {start, start};
    for (const auto &r : spans) {
        if (r.revealed || r.marker == "![") continue;
        const int left = map.visual(r.content), right = map.visual(r.limit);
        if (a <= left && b >= right && (deleting || a < left || b > right)) {
            start = qMin(start, r.start);
            end = qMax(end, r.end);
        }
    }
    return {start, end};
}

QString RichTextProjection::replacement(const QString &source, int left, int right,
                                        const QString &value, int &caret) const
{
    QString close, reopen;
    for (const auto &r : spans) {
        if (r.revealed || r.marker == "![") continue;
        const int a = map.visual(r.content), b = map.visual(r.limit);
        if (left > a && left < b && right > b)
            close.prepend(source.mid(r.limit, r.end-r.limit));
        if (right > a && right < b && left < a)
            reopen += r.marker;
        if (a < left && right < b && value.contains('\n')) {
            close.prepend(source.mid(r.limit, r.end-r.limit));
            reopen += r.marker;
        }
    }
    caret = close.size() + value.size();
    return close + value + reopen;
}

QString RichTextProjection::context(int visual) const
{
    QStringList result;
    const auto &row = blockAt(map.source(visual));
    if (!row.language.isEmpty()) result << row.language;
    if (row.heading) result << "H" + QString::number(row.heading);
    for (const auto &r : spans)
        if (visual >= map.visual(r.content) && visual <= map.visual(r.limit))
            result << (r.href.isEmpty() ? r.marker : r.href);
    return result.join("  ");
}
