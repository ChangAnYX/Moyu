#pragma once
#include <QVariantList>

QVariantList parseNodes(const QString &markdown, const QVariantList &rules, QVariantMap &stableIds);
