#include "HostWindowRegistry.h"
#include <QGuiApplication>
#include <QScreen>
#include <algorithm>
bool HostWindowRegistry::containsPoint(const QPoint &point) const {
    for (const auto &window : m_windows) if (window && window->isVisible() && window->frameGeometry().contains(point)) return true;
    return false;
}
QVariantMap HostWindowRegistry::constrainSnapshot(QVariantMap snapshot) const {
    auto layout = snapshot["layout"].toMap(); auto hosts = layout["floating"].toList();
    for (auto &value : hosts) {
        auto host = value.toMap(); QRect rect(host["x"].toInt(), host["y"].toInt(), std::clamp(host.value("width", 460).toInt(), 240, 4000), std::clamp(host.value("height", 520).toInt(), 180, 3000));
        auto *screen = QGuiApplication::screenAt(rect.topLeft()); if (!screen) screen = QGuiApplication::primaryScreen();
        if (screen) {
            const auto available = screen->availableGeometry(); rect.setSize(rect.size().boundedTo(available.size()));
            rect.moveLeft(std::clamp(rect.x(), available.left(), available.right() - rect.width() + 1));
            rect.moveTop(std::clamp(rect.y(), available.top(), available.bottom() - rect.height() + 1));
        }
        host["x"] = rect.x(); host["y"] = rect.y(); host["width"] = rect.width(); host["height"] = rect.height(); value = host;
    }
    layout["floating"] = hosts; snapshot["layout"] = layout; return snapshot;
}
