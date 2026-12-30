#pragma once
#include "core/EditTransaction.h"
#include <QVector>

struct DocumentSearch {
    QString query;
    QVector<int> offsets;
    void refresh(const QString &text);
    int find(int from, bool previous) const;
    QVector<SourceChange> replacements(const QString &replacement, int at) const;
};
