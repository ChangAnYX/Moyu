#pragma once
#include "core/EditTransaction.h"
#include <QVariantMap>

inline QVariantMap shiftNodeIds(const QVariantMap &ids, const QVector<EditTransaction> &edits)
{
    QVariantMap next;
    for (auto it=ids.cbegin(); it!=ids.cend(); ++it) {
        const auto key = it.key();
        const int split = key.lastIndexOf(':')+1;
        int p = key.mid(split).toInt();
        for (const auto &e : edits) {
            const int limit = e.start + e.removed.size();
            if (e.moveTo >= 0 && p >= e.start && p < limit) {
                p += e.moveTo-e.start;
                continue;
            }
            // Typing at a paragraph's first character edits the existing row.
            if (p == e.start && key.left(split).endsWith(":paragraph:")
                && e.moveTo < 0 && !e.inserted.contains('\n') && !e.removed.contains('\n'))
                continue;
            if (p>=limit) p += e.inserted.size()-e.removed.size();
            else if (p>=e.start) { p=-1; break; }
            if (e.moveTo >= 0 && p>=e.moveTo) p += e.removed.size();
        }
        if (p >= 0) next.insert(key.left(split)+QString::number(p),it.value());
    }
    return next;
}
