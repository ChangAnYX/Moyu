#include "TableCommands.h"

bool editTable(MarkdownDocument &doc, const QString &cmd, int index, SourceSelection before)
{
    const auto &rows = doc.projection().blocks;
    const auto &row = rows[index];
    const auto source = doc.markdown();
    if (!row.table || row.divider || before.anchor < row.start || before.anchor > row.end
        || before.cursor < row.start || before.cursor > row.end) return false;
    int first = index, last = index;
    while (first > 0 && !rows[first].header && rows[first-1].table) --first;
    while (last+1 < rows.size() && rows[last+1].table && !rows[last+1].header) ++last;
    if (!rows[first].header || first == last || !rows[first+1].divider) return false;
    auto pipes = [&](int i) {
        QVector<int> result;
        for (int p=rows[i].start; p<rows[i].end; ++p)
            if (source[p] == '|') result.append(p);
        return result;
    };
    const auto edges = pipes(index);
    const int columns = edges.size()-1;
    if (columns < 1) return false;
    const auto nl = source.mid(rows[first].end,2) == "\r\n" ? QString("\r\n") : QString("\n");
    if (cmd == "insertRow") {
        const int pos = rows[qMax(index,first+1)].end;
        const int caret = pos + nl.size()+2;
        return doc.transact(pos,pos,nl+"|"+QString("  |").repeated(columns),before,{caret,caret});
    }
    if (cmd == "deleteRow") {
        if (row.header) return false;
        const int start = rows[index-1].end;
        const int caret = index < last ? start + nl.size()+1 : rows[index-1].start+1;
        return doc.transact(start,row.end,{},before,{caret,caret});
    }
    const bool insert = cmd == "insertColumn";
    if (!insert && (cmd != "deleteColumn" || columns == 1)) return false;
    int col = 0;
    while (col+1 < columns && edges[col+1] < before.cursor) ++col;
    QVector<SourceChange> edits;
    int delta = 0, caret = 0;
    for (int i=first; i<=last; ++i) {
        const auto e = pipes(i);
        if (e.size() != edges.size()) return false;
        const int start = e[col]+1, end = e[col+1]+1;
        if (insert) edits.append({end,end,rows[i].divider ? " --- |" : "  |"});
        else edits.append({start,end,{}});
        if (i == index) caret = delta + (insert ? end+1 : col+1 == columns ? e[col-1]+1 : start);
        delta += edits.last().text.size() - (edits.last().end-edits.last().start);
    }
    return doc.transactMany(edits,before,{caret,caret});
}
