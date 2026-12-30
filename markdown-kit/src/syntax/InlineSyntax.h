#pragma once
#include <QString>
#include <QVector>

struct InlineSpan {
    int start, content, limit, end;
    QString marker, href;
    bool revealed = false;
    int width = 0;
};

QVector<InlineSpan> parseInline(const QString &text, int begin, int end);
