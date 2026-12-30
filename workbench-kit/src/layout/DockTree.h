#pragma once
#include <QJsonObject>
#include <QStringList>
#include <functional>

// ????????????????????????????????
namespace DockTree {
QJsonArray without(QJsonArray values, const QString &id);
QString firstGroup(const QJsonObject &node);
bool walk(QJsonObject &node, const std::function<bool(QJsonObject &)> &edit);
QString groupOf(const QJsonObject &layout, const QString &tool);
void setGroup(QJsonObject &layout, const QString &id, const QJsonObject &group);
QString areaOf(const QJsonObject &layout, const QString &group);
QString hostOf(const QJsonObject &layout, const QString &group);
QString newId(const QString &prefix);
QJsonObject makeSlot(const QString &groupId);
bool editNodes(QJsonObject &layout, const std::function<bool(QJsonObject &)> &edit);
QJsonObject findSlot(const QJsonObject &layout, const QString &slotId);
QString findSlotForGroup(const QJsonObject &layout, const QString &id);
void detach(QJsonObject &layout, const QString &id);
bool insertArea(QJsonObject &layout, const QString &area, const QString &id);
void normalize(QJsonObject &layout);
QStringList validateLayout(const QJsonObject &layout, const QStringList &registeredIds);
}
