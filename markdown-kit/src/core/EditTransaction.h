#pragma once
#include <QString>

struct SourceSelection {
    int anchor = -1;
    int cursor = -1;
};

struct SourceChange {
    int start, end;
    QString text;
};

struct EditTransaction {
    int start;
    QString removed;
    QString inserted;
    int moveTo;
    int id;
    SourceSelection before;
    SourceSelection after;
};
