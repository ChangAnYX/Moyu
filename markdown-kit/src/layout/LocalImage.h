#pragma once
#include <QString>
#include <QUrl>

namespace LocalImage {
QUrl url(const QString &source);
QString markdown(const QUrl &url);
}
