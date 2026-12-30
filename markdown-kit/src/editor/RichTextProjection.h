#pragma once
#include "core/PositionMapper.h"
#include <QString>
#include "syntax/InlineSyntax.h"
#include "DocumentSearch.h"
#include <QVariantList>

class QTextDocument;

class RichTextProjection
{
public:
    using Span = InlineSpan;
    struct Block {
        int start, content, end;
        QString prefix;
        int heading = 0;
        bool code = false;
        QString openingFence, language;
        bool closingFence = false;
        bool section = false;
        bool table = false;
        bool divider = false;
        bool header = false;
        bool revealed = false;
    };
    void build(const QString &source, const QVariantList &nodes, bool raw = false,
               int activeSource = -1);
    void paint(QTextDocument *document, const QVariantMap &gaps = {},
               const QVariantList &annotations = {}, const DocumentSearch &search = {}) const;
    const Block &blockAt(int source) const;
    QPair<int,int> selection(int a, int b, bool deleting = false) const;
    QString replacement(const QString &source, int left, int right, const QString &value, int &caret) const;
    QString context(int visual) const;
    PositionMapper map;
    QString text;
    QVector<Block> blocks;
    QVector<Span> spans;
    QVariantList customRanges;
private:
    void inlineText(const QString &source, int begin, int end, bool reveal);
    void emitText(const QString &s, int begin, int end);
};
