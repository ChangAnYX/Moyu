#pragma once
#include <QVariantList>

class MarkdownDocument;
QVariantList revisionDiff(const MarkdownDocument &doc, int start, int end, const QString &proposal);
