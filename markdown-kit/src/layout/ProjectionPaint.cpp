#include "editor/RichTextProjection.h"
#include <QTextCursor>
#include <QImageReader>
#include "LocalImage.h"
#include <QTextDocument>
#include <QTextBlock>
#include "theme/ProjectionColors.h"

void RichTextProjection::paint(QTextDocument *doc, const QVariantMap &gaps,
                               const QVariantList &annotations, const DocumentSearch &search) const
{
    QTextCursor c(doc);
    c.beginEditBlock();
    const QString old = doc->toPlainText();
    int first = 0, from = old.size(), to = text.size();
    while (first < from && first < to && old[first] == text[first]) ++first;
    while (from > first && to > first && old[from-1] == text[to-1]) { --from; --to; }
    if (first < from || first < to) {
        c.setPosition(first);
        c.setPosition(from, QTextCursor::KeepAnchor);
        c.insertText(text.mid(first, to-first), QTextCharFormat());
    }
    const bool plain = gaps.isEmpty() && annotations.isEmpty() && search.offsets.isEmpty()
        && spans.isEmpty() && customRanges.isEmpty()
        && std::none_of(blocks.cbegin(),blocks.cend(),[](const auto &row) {
            return row.heading || row.code || row.table || !row.prefix.isEmpty();
        });
    const auto previous=doc->property("_mkPlainRevision");
    const bool stillPlain=previous.isValid() && previous.toInt()==doc->revision()-1;
    if (plain && (stillPlain || (old.isEmpty() && !previous.isValid() && doc->blockCount()==blocks.size()))) {
        c.endEditBlock();
        doc->setProperty("_mkPlainRevision",doc->revision());
        return;
    }
    c.select(QTextCursor::Document);
    c.setCharFormat(QTextCharFormat());
    auto apply = [&](int a, int b, const QTextCharFormat &f) {
        c.setPosition(map.visual(a));
        c.setPosition(map.visual(b), QTextCursor::KeepAnchor);
        c.mergeCharFormat(f);
    };
    QTextCharFormat syntax;
    syntax.setForeground(ProjectionColors::syntax);
    for (const auto &row : blocks) {
        QTextCharFormat f;
        c.setPosition(map.visual(row.start));
        QTextBlockFormat block;
        block.setHeadingLevel(row.heading);
        if (row.table) {
            QList<QTextOption::Tab> tabs;
            for (int i=1; i<=32; ++i) {
                QTextOption::Tab tab;
                tab.position = i * 140;
                tabs.append(tab);
            }
            block.setTabPositions(tabs);
            if (row.header) f.setFontWeight(QFont::Bold);
            if (row.divider) f.setForeground(QColor("#8CA59B"));
            f.setBackground(QColor(row.header ? "#E4F0EB" : "#F4F8F6"));
        } else if (row.heading) {
            block.setTopMargin(8);
            block.setBottomMargin(4);
            f.setFontWeight(QFont::Bold);
            f.setProperty(QTextFormat::FontSizeAdjustment, qMax(1, 5 - row.heading));
        } else if (row.code) {
            f.setFontFamilies({"Consolas", "monospace"});
            block.setLeftMargin(10);
            block.setBackground(QColor("#F0F4F2"));
            if (!row.openingFence.isEmpty() || row.closingFence) f.setForeground(ProjectionColors::syntax);
            if (!row.language.isEmpty()) f.setFontWeight(QFont::DemiBold);
        } else if (row.prefix.startsWith('>')) {
            block.setLeftMargin(12);
            f.setForeground(QColor("#56736B"));
        }
        if (!gaps.isEmpty())
            block.setBottomMargin(block.bottomMargin() + gaps.value(QString::number(row.end)).toReal());
        c.setBlockFormat(block);
        c.setBlockCharFormat(f);
        if (!f.isEmpty()) apply(row.start, row.end, f);
        if (row.revealed && row.content > row.start) apply(row.start, row.content, syntax);
    }
    for (const auto &r : spans) {
        QTextCharFormat f;
        if (r.marker == "![") {
            if (r.revealed) continue;
            const auto url = LocalImage::url(r.href);
            if (!url.isValid()) continue;
            QImage image = doc->resource(QTextDocument::ImageResource, url).value<QImage>();
            if (image.isNull()) {
                QImageReader reader(url.toLocalFile());
                image = reader.read();
                if (image.isNull()) continue;
                doc->addResource(QTextDocument::ImageResource,url,image);
            }
            QTextImageFormat picture;
            picture.setName(url.toString());
            const int width = r.width ? qBound(16,r.width,2048) : qMin(image.width(),480);
            picture.setWidth(width);
            picture.setHeight(qreal(image.height()) * width / image.width());
            c.setPosition(map.visual(r.start));
            c.setPosition(map.visual(r.end),QTextCursor::KeepAnchor);
            c.setCharFormat(picture);
            continue;
        }
        if (r.marker.startsWith('`')) {
            f.setFontFamilies({"Consolas", "monospace"});
            f.setBackground(QColor("#E9F0ED"));
        } else if (r.marker == "~~") f.setFontStrikeOut(true);
        else if (!r.href.isEmpty()) {
            f.setAnchor(true);
            f.setAnchorHref(r.href);
            f.setFontUnderline(true);
            f.setForeground(ProjectionColors::link);
        } else {
            if (r.marker.size() >= 2) f.setFontWeight(QFont::Bold);
            if (r.marker.size() != 2) f.setFontItalic(true);
        }
        apply(r.content, r.limit, f);
        if (r.revealed) {
            apply(r.start, r.content, syntax);
            apply(r.limit, r.end, syntax);
        }
    }
    for (const auto &value : customRanges) {
        const auto n = value.toMap();
        QTextCharFormat format;
        const auto kind = n["kind"].toString();
        const auto attrs = n["attributes"].toMap();
        if (kind == "inline") format.setBackground(QColor("#FFF0B9"));
        else format.setForeground(kind == "reference" ? ProjectionColors::link : ProjectionColors::syntax);
        const auto color = QColor::fromString(attrs.value("color").toString());
        if (color.isValid()) format.setForeground(color);
        const bool header = kind == "container";
        apply(n[header ? "headerStart" : "contentStart"].toInt(),
              n[header ? "headerEnd" : "contentEnd"].toInt(),format);
    }
    QTextCharFormat annotation;
    annotation.setUnderlineStyle(QTextCharFormat::SingleUnderline);
    annotation.setUnderlineColor(ProjectionColors::annotation);
    for (const auto &value : annotations) {
        const auto range = value.toMap();
        const int start = range.value("start").toInt(), end = range.value("end").toInt();
        if (map.visual(start) < map.visual(end)) apply(start, end, annotation);
    }
    QTextCharFormat highlight;
    highlight.setBackground(QColor("#FFE49A"));
    for (int pos : search.offsets) apply(pos,pos+search.query.size(),highlight);
    c.endEditBlock();
    doc->setProperty("_mkPlainRevision",plain ? QVariant(doc->revision()) : QVariant(-1));
}
