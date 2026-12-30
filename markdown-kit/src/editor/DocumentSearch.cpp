#include "DocumentSearch.h"
#include <QTextBoundaryFinder>
#include <algorithm>

void DocumentSearch::refresh(const QString &text)
{
    offsets.clear();
    if (query.isEmpty()) return;
    QTextBoundaryFinder boundary(QTextBoundaryFinder::Grapheme,text);
    for (int pos=0; (pos=text.indexOf(query,pos)) >= 0;) {
        boundary.setPosition(pos);
        if (boundary.isAtBoundary()) {
            boundary.setPosition(pos+query.size());
            if (boundary.isAtBoundary()) {
                offsets.append(pos);
                pos += query.size();
                continue;
            }
        }
        ++pos;
    }
}

int DocumentSearch::find(int from, bool previous) const
{
    if (offsets.isEmpty()) return -1;
    auto it = std::lower_bound(offsets.cbegin(), offsets.cend(), from);
    if (previous) return it == offsets.cbegin() ? offsets.last() : *std::prev(it);
    return it == offsets.cend() ? offsets.first() : *it;
}

QVector<SourceChange> DocumentSearch::replacements(const QString &replacement, int at) const
{
    QVector<SourceChange> changes;
    for (int pos : offsets)
        if (at == -1 || pos == at) changes.append({pos,pos+int(query.size()),replacement});
    return changes;
}
