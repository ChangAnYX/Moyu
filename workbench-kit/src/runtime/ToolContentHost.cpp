#include "ToolContentHost.h"
#include "../core/ToolRegistry.h"
#include <QQmlContext>
ToolContentHost::ToolContentHost(ToolRegistry *registry, QObject *parent) : QObject(parent), m_registry(registry) {}
ToolContentHost::~ToolContentHost() { releaseContents(); }
void ToolContentHost::parkContents() {
    for (auto &entry : m_contents) if (entry.item) {
        QObject::disconnect(entry.width); QObject::disconnect(entry.height);
        entry.item->setVisible(false); entry.item->setParentItem(nullptr);
    }
}
void ToolContentHost::releaseContents() {
    for (auto &entry : m_contents) {
        QObject::disconnect(entry.width); QObject::disconnect(entry.height);
        if (entry.item) { auto *item = entry.item.data(); entry.item = nullptr; delete item; }
    }
    m_contents.clear();
}
QObject *ToolContentHost::contentItem(const QString &id) const { return m_contents.value(id).item; }
QObject *ToolContentHost::attachView(const QString &id, QQuickItem *host) {
    if (!host || !m_registry->contains(id)) return nullptr;
    auto &entry = m_contents[id];
    if (!entry.item) {
        auto *component = m_registry->component(id); if (!component) return nullptr;
        auto *context = component->creationContext(); if (!context) context = qmlContext(component);
        auto *object = component->create(context); auto *item = qobject_cast<QQuickItem *>(object);
        if (!item) { const auto error = component->errorString(); delete object; emit contentError(id, error.isEmpty() ? "ToolView content must be an Item" : error); return nullptr; }
        item->setParent(this); entry.item = item;
    }
    QObject::disconnect(entry.width); QObject::disconnect(entry.height);
    auto *item = entry.item.data(); item->setParentItem(host); item->setPosition({0, 0});
    item->setSize(host->size()); item->setVisible(true);
    entry.width = connect(host, &QQuickItem::widthChanged, item, [host, item] { item->setWidth(host->width()); });
    entry.height = connect(host, &QQuickItem::heightChanged, item, [host, item] { item->setHeight(host->height()); });
    return item;
}
