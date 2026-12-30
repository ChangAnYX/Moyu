#pragma once
#include <QObject>
class DockLayout;
class HostWindowRegistry;
class LayoutPersistence : public QObject {
    Q_OBJECT
public:
    LayoutPersistence(DockLayout *layout, HostWindowRegistry *windows, QObject *parent = nullptr);
    QString storagePath() const { return m_path; }
    void setStoragePath(const QString &path);
    bool save(const QString &path = {});
    bool load(const QString &path = {});
signals:
    void storagePathChanged();
    void error(const QString &message);
private:
    DockLayout *m_layout;
    HostWindowRegistry *m_windows;
    QString m_path;
    bool fail(const QString &message) { emit error(message); return false; }
};
