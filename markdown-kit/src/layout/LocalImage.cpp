#include "LocalImage.h"
#include <QDir>
#include <QFileInfo>
#include <QImageReader>

QUrl LocalImage::url(const QString &source)
{
    const QUrl u(source);
    const auto path = QDir::fromNativeSeparators(u.isLocalFile() ? u.toLocalFile() : source);
    if (!QDir::isAbsolutePath(path) || path.startsWith("//") || path.startsWith(':')
        || (!u.host().isEmpty() && u.isLocalFile())) return {};
    const auto suffix = QFileInfo(path).suffix().toLower();
    if (suffix != "png" && suffix != "jpeg" && suffix != "jpg" && suffix != "bmp" && suffix != "webp")
        return {};
    if (!QFileInfo(path).isFile()) return {};
    return QUrl::fromLocalFile(path);
}

QString LocalImage::markdown(const QUrl &u)
{
    if (!u.isLocalFile() || !url(u.toString()).isValid() || !QImageReader(u.toLocalFile()).canRead())
        return {};
    return "![](" + QString::fromLatin1(u.toEncoded().replace("(", "%28").replace(")", "%29")) + ")";
}
