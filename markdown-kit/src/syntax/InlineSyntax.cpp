#include "InlineSyntax.h"
#include <QRegularExpression>
#include <algorithm>

namespace {
void scan(const QString &s, int begin, int end, QVector<InlineSpan> &out, bool allowLinks)
{
    static const QRegularExpression link(QStringLiteral(
        R"md((!?)\[([^\]\n]*)\]\(([^)\n]+)\)(?:\{width=([0-9]{1,4})\})?)md"));
    struct Open { int start; QString marker; };
    QVector<Open> stack;
    for (int i = begin; i < end;) {
        const auto ch = s[i];
        if (ch == '\\') { i += 2; continue; }
        if (ch == '`') {
            int n = 1;
            while (i+n < end && s[i+n] == ch) ++n;
            const auto marker = s.mid(i,n);
            const auto close = QStringView(s).left(end).indexOf(marker, i+n);
            if (close > i+n) {
                out.append({i,i+n,int(close),int(close+n),marker,{}});
                i = close+n;
            } else i += n;
            continue;
        }
        if (allowLinks && (ch == '[' || ch == '!')) {
            const auto m = link.matchView(QStringView(s).left(end), i,
                QRegularExpression::NormalMatch, QRegularExpression::AnchorAtOffsetMatchOption);
            if (m.hasMatch()) {
                const bool image = m.capturedLength(1) != 0;
                const int first = m.capturedStart(2), last = m.capturedEnd(2);
                const int limit = image ? m.capturedEnd() : m.capturedEnd(3)+1;
                out.append({i,first,last,limit,image ? "![" : "[",m.captured(3),false,m.captured(4).toInt()});
                if (!image) scan(s,first,last,out,false);
                i = limit;
                continue;
            }
        }
        if (ch != '*' && ch != '_' && ch != '~') { ++i; continue; }
        int limit = i+1;
        while (limit < end && s[limit] == ch) ++limit;
        const bool wordLeft = i > begin && s[i-1].isLetterOrNumber();
        const bool wordRight = limit < end && s[limit].isLetterOrNumber();
        const bool close = i > begin && !s[i-1].isSpace() && !(ch == '_' && wordRight);
        const bool open = limit < end && !s[limit].isSpace() && !(ch == '_' && wordLeft);
        // Consume adjacent closing markers from the innermost open span first.
        while (close && !stack.isEmpty() && stack.last().marker.front() == ch
               && stack.last().marker.size() <= limit-i) {
            const auto top = stack.takeLast();
            const int n = top.marker.size();
            out.append({top.start,top.start+n,i,i+n,top.marker,{}});
            i += n;
        }
        while (open && i < limit && stack.size() < 16) {
            const int n = qMin(2,limit-i);
            if (ch == '~' && n < 2) break;
            stack.append({i,s.mid(i,n)});
            i += n;
        }
        i = limit;
    }
}
}

QVector<InlineSpan> parseInline(const QString &s, int begin, int end)
{
    QVector<InlineSpan> spans;
    scan(s,begin,end,spans,true);
    std::sort(spans.begin(),spans.end(),[](const auto &a,const auto &b){return a.start < b.start;});
    return spans;
}
