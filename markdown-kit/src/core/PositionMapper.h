#pragma once
#include <QVector>

// A collapsed run has two source affinities (before/after the delimiters).
class PositionMapper
{
public:
    void append(int sourceLength, int displayLength) {
        const int v = last.size() - 1;
        const int s = forward.size() - 1;
        for (int i = 1; i <= sourceLength; ++i)
            forward.append(v + i * displayLength / sourceLength);
        for (int i = 1; i <= displayLength; ++i) {
            first.append(s + (i * sourceLength + displayLength - 1) / displayLength);
            last.append(first.last());
        }
        last.last() = s + sourceLength;
    }
    int visual(int s) const { return forward[qBound(0, s, int(forward.size()) - 1)]; }
    int source(int v, bool right = true) const {
        return (right ? last : first)[qBound(0, v, int(last.size()) - 1)];
    }
private:
    QVector<int> forward{0}, first{0}, last{0};
};
