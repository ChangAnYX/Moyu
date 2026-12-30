#pragma once
#include <QRegularExpression>

namespace BlockSyntax {
struct Prefix {
    QString text, indent, number;
    int heading = 0;
    bool list = false;
    QString continued() const {
        QString next = text;
        if (!number.isEmpty()) next.replace(indent.size(), number.size(), QString::number(number.toInt()+1));
        if (next.contains('[')) next[next.indexOf('[')+1] = ' ';
        return next;
    }
};

inline Prefix prefix(QStringView line)
{
    static const QRegularExpression pattern(QStringLiteral(
        R"md(^(?:(#{1,6}|>)[ \t]|([ \t]*)(?:[-+*]|([0-9]{1,9})[.)])[ \t](?:\[[ Xx]\][ \t])?))md"));
    const auto m = pattern.matchView(line);
    return {m.captured(), m.captured(2), m.captured(3),
            m.captured(1).startsWith('#') ? int(m.capturedLength(1)) : 0, m.hasCaptured(2)};
}

inline bool fenceLine(QStringView line, QString &open)
{
    const auto t = line.trimmed();
    if (!t.startsWith(u"```") && !t.startsWith(u"~~~")) return false;
    int n = 3;
    while (n < t.size() && t[n] == t.front()) ++n;
    if (open.isEmpty()) {
        if (t.front() == '`' && t.mid(n).contains('`')) return false;
        open = t.left(n).toString();
    } else if (t.startsWith(open) && t.mid(n).trimmed().isEmpty()) {
        open.clear();
    } else return false;
    return true;
}
}
