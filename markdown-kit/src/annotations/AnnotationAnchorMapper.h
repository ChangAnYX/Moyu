#pragma once

struct AnnotationAnchorMapper {
    int start, removed, inserted, moveTo;

    // Half-open ranges: an anchor touching the moved span is not inside it.
    bool update(int &a, int &b) const {
        const int end = start + removed;
        if (moveTo >= 0) {
            if (a >= start && b <= end) {
                a += moveTo - start;
                b += moveTo - start;
                return true;
            }
            if (a < end && b > start) return false;
            if (a >= end) { a -= removed; b -= removed; }
            if (a >= moveTo) { a += removed; b += removed; }
            else if (b > moveTo) b += removed;
            return true;
        }
        const int delta = inserted - removed;
        if (end <= a) { a += delta; b += delta; }
        else if (start < b) {
            if (start <= a && end >= b) return false;
            if (start <= a) a = start + inserted;
            b = end < b ? b + delta : start + inserted;
        }
        return true;
    }
};
