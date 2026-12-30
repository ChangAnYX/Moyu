#pragma once
#include <QTextBoundaryFinder>

namespace TextBoundary {
inline bool valid(const QString &s, int pos)
{
    if (pos < 0 || pos > s.size()) return false;
    if (pos == 0 || pos == s.size()) return true;
    QTextBoundaryFinder finder(QTextBoundaryFinder::Grapheme, s);
    finder.setPosition(pos);
    return finder.isAtBoundary();
}

inline bool range(const QString &s, int start, int end)
{
    return start <= end && valid(s, start) && valid(s, end);
}
}
