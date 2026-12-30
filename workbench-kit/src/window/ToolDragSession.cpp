#include "ToolDragSession.h"
#include "HostWindowRegistry.h"
#include "../layout/DockLayout.h"
#include <QGuiApplication>
#include <QDrag>
#include <QMimeData>
#include <QPainter>
#include <QKeyEvent>
#include <QCursor>
#include <QJsonDocument>
#include <QUuid>
namespace { const char *mimeType = "application/x-workbenchkit-tool"; }
ToolDragSession::ToolDragSession(DockLayout *layout, HostWindowRegistry *windows, QObject *parent)
    : QObject(parent), m_layout(layout), m_windows(windows) {}
bool ToolDragSession::eventFilter(QObject *, QEvent *event) {
    if (m_dragging && event->type() == QEvent::KeyPress && static_cast<QKeyEvent *>(event)->key() == Qt::Key_Escape) m_cancelled = true;
    return false;
}
bool ToolDragSession::startDrag(QQuickItem *source, const QString &kind, const QString &id) {
    if (m_dragging || !source || !source->window() || (kind != "view" && kind != "group")) return false;
    const auto gid = kind == "view" ? m_layout->groupForTool(id) : id;
    if (m_layout->group(gid).isEmpty()) return false;
    const auto views = m_layout->group(gid)["views"].toStringList();
    if (kind == "view" && !m_layout->tool(id).value("movable", true).toBool()) return false;
    if (kind == "group") for (const auto &view : views) if (!m_layout->tool(view).value("movable", true).toBool()) return false;
    m_dragging = true; m_cancelled = false; m_token = QUuid::createUuid().toString(); emit draggingChanged();
    QDrag drag(source->window()); auto *mime = new QMimeData;
    mime->setData(mimeType, QJsonDocument(QJsonObject{{"token", m_token}, {"kind", kind}, {"id", id}}).toJson(QJsonDocument::Compact));
    drag.setMimeData(mime); QPixmap pixmap(240, 40); pixmap.fill(QColor("#303842"));
    QPainter painter(&pixmap); painter.setPen(Qt::white);
    painter.drawText(QRect(12, 0, 220, 40), Qt::AlignVCenter, kind == "view" ? m_layout->tool(id)["title"].toString() : m_layout->group(gid)["title"].toString()); painter.end();
    drag.setPixmap(pixmap); drag.setHotSpot({12, 16});
    qApp->installEventFilter(this); const auto result = drag.exec(Qt::MoveAction); qApp->removeEventFilter(this);
    const auto position = QCursor::pos();
    const bool outside = result == Qt::IgnoreAction && !m_cancelled && !m_windows->containsPoint(position) && QGuiApplication::mouseButtons() == Qt::NoButton;
    m_dragging = false; m_token.clear(); emit draggingChanged();
    if (outside) return m_layout->floatItem(kind, id, position.x() - 60, position.y() - 20);
    return result == Qt::MoveAction;
}
bool ToolDragSession::dropPayload(const QString &payload, const QString &slot, const QString &mode, int index) {
    const auto data = QJsonDocument::fromJson(payload.toUtf8()).object();
    if (!m_dragging || data["token"].toString() != m_token) return false;
    const auto kind = data["kind"].toString(), id = data["id"].toString();
    if (mode.startsWith("area:")) return m_layout->moveToArea(kind, id, mode.mid(5));
    if (QStringList{"left", "right", "top", "bottom"}.contains(mode)) return m_layout->split(kind, id, slot, mode);
    if (mode == "slot" && kind == "group") return m_layout->moveGroup(id, slot, index);
    const auto target = m_layout->activeGroup(slot); if (target.isEmpty()) return false;
    return kind == "view" ? m_layout->moveTool(id, target, index) : m_layout->mergeGroup(id, target);
}
