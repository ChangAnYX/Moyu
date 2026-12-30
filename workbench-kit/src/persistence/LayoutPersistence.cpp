#include "LayoutPersistence.h"
#include "../layout/DockLayout.h"
#include "../window/HostWindowRegistry.h"
#include <QFile>
#include <QFileInfo>
#include <QSaveFile>
#include <QDir>
#include <QJsonDocument>
LayoutPersistence::LayoutPersistence(DockLayout *layout, HostWindowRegistry *windows, QObject *parent)
    : QObject(parent), m_layout(layout), m_windows(windows) {}
void LayoutPersistence::setStoragePath(const QString &path) { if (m_path != path) { m_path = path; emit storagePathChanged(); } }
bool LayoutPersistence::save(const QString &path) {
    const auto filename = path.isEmpty() ? m_path : path; if (filename.isEmpty()) return fail("Layout storage path is empty");
    if (!QDir().mkpath(QFileInfo(filename).absolutePath())) return fail("Cannot create layout directory");
    QSaveFile file(filename); if (!file.open(QIODevice::WriteOnly)) return fail(file.errorString());
    const auto bytes = QJsonDocument::fromVariant(m_layout->snapshot()).toJson(QJsonDocument::Indented);
    if (file.write(bytes) != bytes.size() || !file.commit()) return fail(file.errorString()); return true;
}
bool LayoutPersistence::load(const QString &path) {
    QFile file(path.isEmpty() ? m_path : path); if (!file.open(QIODevice::ReadOnly)) return fail(file.errorString());
    if (file.size() > 8 * 1024 * 1024) return fail("Layout file is too large");
    QJsonParseError error; const auto doc = QJsonDocument::fromJson(file.readAll(), &error);
    if (error.error != QJsonParseError::NoError || !doc.isObject()) return fail("Invalid layout JSON: " + error.errorString());
    return m_layout->restore(m_windows->constrainSnapshot(doc.toVariant().toMap()));
}
