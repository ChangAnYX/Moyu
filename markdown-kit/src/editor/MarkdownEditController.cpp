#include "MarkdownEditController.h"
#include "syntax/BlockSyntax.h"
#include "TableCommands.h"
#include <QClipboard>
#include <QMimeData>
#include "layout/LocalImage.h"
#include <QGuiApplication>
#include <QTextBoundaryFinder>

bool MarkdownEditController::run(const QString &cmd, int left, int right, int cursor,
                                 const QString &arg)
{
    if (!m_document) return false;
    const auto &view = m_document->projection();
    const QString source = m_document->markdown();
    if (left < 0 || right < left || right > view.text.size()) return false;
    const bool empty = left == right;
    const bool erase = cmd == "backspace" || cmd == "delete" || cmd == "cut";
    auto [a,b] = view.selection(left, right, erase);
    const SourceSelection before = cursor == left ? SourceSelection{b,a} : SourceSelection{a,b};
    auto change = [&](int start, int end, const QString &s, int anchor = -1, int caret = -1) {
        if (anchor < 0) anchor = start + s.size();
        if (caret < 0) caret = anchor;
        return m_document->transact(start, end, s, before, {anchor, caret});
    };
    const auto &row = view.blockAt(a);
    auto replaceSelection = [&](const QString &value) {
        if (!empty && left == 0 && right == view.text.size())
            return change(0, source.size(), value);
        int offset;
        const auto inserted = view.replacement(source,left,right,value,offset);
        return change(a,b,inserted,a+offset);
    };
    const bool backwards = cursor == left && !empty;
    auto directed = [&](int start, int end) {
        return backwards ? SourceSelection{end,start} : SourceSelection{start,end};
    };
    const auto &rows = view.blocks;
    const int index = int(&row - rows.constData());
    const auto prefix = BlockSyntax::prefix(row.prefix);
    const bool tab = cmd == "nextCell" || cmd == "previousCell";
    if ((tab && prefix.list) || cmd == "block" || cmd == "heading") {
        if (row.code || row.table || (!tab && arg.isEmpty())) return false;
        const int last = int(&view.blockAt(qMax(a,b-1)) - rows.constData());
        bool remove = true;
        for (int i=index; i<=last; ++i) {
            const auto &r = rows[i];
            if (r.code || r.table || r.section) return false;
            remove &= r.prefix == arg;
        }
        QVector<SourceChange> changes;
        for (int i=index; i<=last; ++i) {
            const auto &r = rows[i];
            const auto p = BlockSyntax::prefix(r.prefix);
            if (tab) {
                if (!p.list) continue;
                if (cmd == "nextCell") changes.append({r.start,r.start,"  "});
                else if (!p.indent.isEmpty())
                    changes.append({r.start,r.start+(p.indent.startsWith("  ") ? 2 : 1),{}});
            } else {
                const int end = cmd == "heading" && r.heading ? r.content : remove ? r.content : r.start;
                changes.append({r.start,end,remove ? QString() : arg});
            }
        }
        auto mapped = [&](int offset) {
            int delta = 0;
            for (const auto &e : changes) {
                if (e.start > offset) break;
                delta += e.text.size() - (qMin(offset,e.end)-e.start);
            }
            return offset + delta;
        };
        return changes.isEmpty() || m_document->transactMany(changes,before,directed(mapped(a),mapped(b)));
    }
    if (cmd == "insertRow" || cmd == "deleteRow" || cmd == "insertColumn" || cmd == "deleteColumn")
        return editTable(*m_document,cmd,index,before);
    if (tab) {
        if (!row.table) return false;
        const bool previous = cmd == "previousCell";
        int index = int(&row - rows.constData());
        for (; index >= 0 && index < rows.size() && rows[index].table; index += previous ? -1 : 1) {
            const auto &r = rows[index];
            if (r.divider) continue;
            const int cell = previous ? source.lastIndexOf('|', qMin(a-1, r.end-2))
                                      : source.indexOf('|', qMax(a, r.start));
            int p = cell;
            if (previous && &row == &r && a <= r.start+1) continue;
            if (previous && &row == &r && p > r.start) p = source.lastIndexOf('|', p-1);
            else if (previous && &row == &r) continue;
            if (p < r.start || p >= r.end-1) continue;
            const int limit = source.indexOf('|', p+1);
            int first = p+1, last = limit;
            while (first < last && source[first].isSpace()) ++first;
            while (last > first && source[last-1].isSpace()) --last;
            m_document->selectSource(first,last);
            return true;
        }
        if (previous) return true;
        return editTable(*m_document,"insertRow",int(&row - rows.constData()),before);
    }
    if (cmd == "copy" || cmd == "cut") {
        if (empty) return false;
        QString copied = view.text.mid(left, right-left);
        // Keep plain-text copy independent of which paragraph is currently open.
        if (row.revealed || view.blockAt(b).revealed) {
            RichTextProjection folded;
            folded.build(source, m_document->nodes());
            const int start = folded.map.visual(a), end = folded.map.visual(b);
            if (end > start) copied = folded.text.mid(start, end - start);
        }
        QGuiApplication::clipboard()->setText(copied);
        if (cmd == "copy") return true;
    }
    if (cmd == "insertImage" && !row.code) {
        const auto md = LocalImage::markdown(LocalImage::url(arg));
        return !md.isEmpty() && replaceSelection(md);
    }
    if (cmd == "resizeImage") {
        const int width = arg.toInt();
        if (width < 16 || width > 2048) return false;
        for (const auto &r : view.spans) {
            if (r.marker != "![" || a < r.start || a > r.end) continue;
            const int pos = source.indexOf(')',r.limit)+1;
            return change(pos,r.end,"{width="+QString::number(width)+"}",pos);
        }
        return false;
    }
    if (cmd == "paste" && !row.code) {
        const auto *mime = QGuiApplication::clipboard()->mimeData();
        if (mime && mime->hasUrls()) {
            QStringList images;
            for (const auto &url : mime->urls()) {
                const auto md = LocalImage::markdown(url);
                if (!md.isEmpty()) images.append(md);
            }
            if (!images.isEmpty()) return replaceSelection(images.join('\n'));
        }
        if (mime && mime->hasImage() && !mime->hasText()) {
            const auto image = QGuiApplication::clipboard()->image();
            if (image.isNull()) return false;
            emit imagePasteRequested(image);
            return true;
        }
    }
    if (cmd == "paste" || cmd == "input") {
        QString value = cmd == "paste" ? QGuiApplication::clipboard()->text() : arg;
        if (value.isEmpty()) return false;
        value.replace("\r\n", "\n").replace('\r', '\n');
        const QString marker = m_marker;
        if (!marker.isEmpty() && empty && !value.contains('\n') && !value.trimmed().isEmpty()) {
            const int inside = view.map.source(left,false);
            bool extend = inside < a && source.mid(inside,a-inside) == marker;
            for (const auto &span : view.spans)
                if (span.revealed && span.limit == a && span.marker == marker) extend = true;
            const int caret = (extend ? inside : a + marker.size()) + value.size();
            const bool ok = extend ? change(inside,inside,value,caret)
                                   : change(a,b,marker+value+marker,caret);
            m_marker = marker;
            emit typingMarkerChanged();
            return ok;
        }
        return replaceSelection(value);
    }
    if (cmd == "enter") {
        const QString nl = source.mid(row.end,2) == "\r\n" || (row.end == source.size() && source.contains("\r\n"))
            ? "\r\n" : "\n";
        if (row.code) {
            if (empty && a == row.end && !row.openingFence.isEmpty()) {
                bool closed = false;
                for (int i=index+1; i<rows.size() && rows[i].code; ++i)
                    if (rows[i].closingFence) { closed = true; break; }
                const auto indent = source.mid(row.start,a-row.start).section(row.openingFence,0,0);
                if (!closed) return change(a,a,nl+indent+nl+indent+row.openingFence,a+nl.size()+indent.size());
            }
            return replaceSelection(nl);
        }
        if (!row.heading && !row.prefix.isEmpty() && empty && row.content == row.end)
            return change(row.start, row.end, {});
        const auto continuation = row.heading ? QString() : prefix.continued();
        if (!prefix.number.isEmpty() && empty && a >= row.content) {
            QVector<SourceChange> edits{{a,a,nl+continuation}};
            int number = prefix.number.toInt()+1;
            for (int i=index+1; i<rows.size(); ++i) {
                const auto p = BlockSyntax::prefix(rows[i].prefix);
                if (!p.list || p.indent.size() < prefix.indent.size()) break;
                if (p.indent.size() > prefix.indent.size()) continue;
                if (p.number.isEmpty() || p.text.at(p.indent.size()+p.number.size()) !=
                    prefix.text.at(prefix.indent.size()+prefix.number.size())) break;
                const int pos = rows[i].start + p.indent.size();
                edits.append({pos,pos+int(p.number.size()),QString::number(++number)});
            }
            const int pos = a + nl.size() + continuation.size();
            return m_document->transactMany(edits,before,{pos,pos});
        }
        return replaceSelection(nl + continuation);
    }
    if (erase) {
        if (!empty) {
            if (left == 0 && right == view.text.size()) return change(0,source.size(),{});
            return replaceSelection({});
        }
        if (cmd == "backspace" && !row.prefix.isEmpty() &&
            (!row.revealed ? a <= row.content : a == row.start || a == row.content))
            return change(row.start,row.content,{});
        QTextBoundaryFinder finder(QTextBoundaryFinder::Grapheme, view.text);
        finder.setPosition(left);
        int other = cmd == "delete" ? finder.toNextBoundary() : finder.toPreviousBoundary();
        if (other < 0) return false;
        const auto [start,end] = view.selection(qMin(left,other),qMax(left,other),true);
        return change(start,end,{});
    }
    if (cmd == "format") {
        if (arg.isEmpty() || row.code) return false;
        if (empty) {
            m_marker = m_marker == arg ? QString() : arg;
            if (m_marker.isEmpty()) {
                for (const auto &span : view.spans) {
                    if (span.revealed && span.marker == arg && span.limit == a) {
                        const int end = view.map.visual(span.end);
                        emit m_document->selectionRequested(end, end);
                        break;
                    }
                }
            }
            emit typingMarkerChanged();
            return true;
        }
        for (const auto &r : view.spans) {
            if (r.marker == arg && a >= r.content && b <= r.limit) {
                const int n = r.content - r.start;
                return m_document->transactMany({{r.start,r.content,{}},{r.limit,r.end,{}}},
                                               before,directed(a-n,b-n));
            }
        }
        const auto value = source.mid(a,b-a);
        if (value.contains('\n')) return false;
        const int n = arg.size();
        return m_document->transactMany({{a,a,arg},{b,b,arg}},before,directed(a+n,b+n));
    }
    if (cmd == "task" && row.prefix.contains('[')) {
        const int mark = row.start + row.prefix.indexOf('[') + 1;
        return change(mark,mark+1,source[mark] == ' ' ? "x" : " ",before.anchor,before.cursor);
    }
    return false;
}
