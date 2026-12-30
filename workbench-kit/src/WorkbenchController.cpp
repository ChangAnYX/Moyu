#include "WorkbenchController.h"
#include "core/ToolRegistry.h"
#include "layout/DockLayout.h"
#include "runtime/ToolContentHost.h"
#include "window/HostWindowRegistry.h"
#include "window/ToolDragSession.h"
#include "persistence/LayoutPersistence.h"

WorkbenchController::WorkbenchController(QObject *parent) : QObject(parent) {
    m_registry = new ToolRegistry(this);
    m_dock = new DockLayout(m_registry, this);
    m_content = new ToolContentHost(m_registry, this);
    m_windows = new HostWindowRegistry(this);
    m_drag = new ToolDragSession(m_dock, m_windows, this);
    m_persistence = new LayoutPersistence(m_dock, m_windows, this);
    connect(m_registry, &ToolRegistry::changed, this, &WorkbenchController::registryChanged);
    connect(m_dock, &DockLayout::layoutChanged, this, &WorkbenchController::layoutChanged);
    connect(m_dock, &DockLayout::stateChanged, this, &WorkbenchController::stateChanged);
    connect(m_dock, &DockLayout::floatingIdsChanged, this, &WorkbenchController::floatingIdsChanged);
    connect(m_dock, &DockLayout::operationCommitted, this, &WorkbenchController::operationCommitted);
    connect(m_dock, &DockLayout::aboutToChange, m_content, &ToolContentHost::parkContents);
    connect(m_dock, &DockLayout::errorChanged, this, [this] { reportError(m_dock->lastError()); });
    connect(m_registry, &ToolRegistry::error, this, &WorkbenchController::reportError);
    connect(m_persistence, &LayoutPersistence::error, this, &WorkbenchController::reportError);
    connect(m_persistence, &LayoutPersistence::storagePathChanged, this, &WorkbenchController::storagePathChanged);
    connect(m_drag, &ToolDragSession::draggingChanged, this, &WorkbenchController::draggingChanged);
    connect(m_content, &ToolContentHost::contentError, this, &WorkbenchController::contentError);
}
WorkbenchController::~WorkbenchController() { m_content->releaseContents(); }
void WorkbenchController::reportError(const QString &message) { m_lastError = message; emit errorChanged(); }
QVariantMap WorkbenchController::layout() const { return m_dock->layout(); }
int WorkbenchController::stateRevision() const { return m_dock->stateRevision(); }
QStringList WorkbenchController::floatingIds() const { return m_dock->floatingIds(); }
QVariantList WorkbenchController::tools() const { return m_registry->tools(); }
QVariantMap WorkbenchController::tool(const QString &id) const { return m_registry->tool(id); }
QString WorkbenchController::storagePath() const { return m_persistence->storagePath(); }
void WorkbenchController::setStoragePath(const QString &path) { m_persistence->setStoragePath(path); }
bool WorkbenchController::dragging() const { return m_drag->dragging(); }
bool WorkbenchController::registerTool(const QVariantMap &definition, QQmlComponent *component) {
    if (m_dock->initialized()) { reportError("Register ToolViews before initialize()"); return false; }
    return m_registry->registerTool(definition, component);
}
void WorkbenchController::registerWindow(const QString &id, QQuickWindow *window) { m_windows->registerWindow(id, window); }
QObject *WorkbenchController::attachView(const QString &id, QQuickItem *host) { return m_content->attachView(id, host); }
QObject *WorkbenchController::contentItem(const QString &id) const { return m_content->contentItem(id); }
void WorkbenchController::releaseContents() { m_content->releaseContents(); }
void WorkbenchController::triggerAction(const QString &id, const QString &action) { emit actionTriggered(id, action); }
bool WorkbenchController::startDrag(QQuickItem *item, const QString &kind, const QString &id) { return m_drag->startDrag(item, kind, id); }
bool WorkbenchController::dropPayload(const QString &payload, const QString &slot, const QString &mode, int index) { return m_drag->dropPayload(payload, slot, mode, index); }
bool WorkbenchController::save(const QString &path) { return m_persistence->save(path); }
bool WorkbenchController::load(const QString &path) { return m_persistence->load(path); }
QVariantMap WorkbenchController::group(const QString &id) const { return m_dock->group(id); }
void WorkbenchController::initialize() { m_dock->initialize(); }
void WorkbenchController::resetLayout() { m_dock->resetLayout(); }
QString WorkbenchController::groupForTool(const QString &id) const { return m_dock->groupForTool(id); }
QString WorkbenchController::slotForGroup(const QString &id) const { return m_dock->slotForGroup(id); }
QString WorkbenchController::hostForGroup(const QString &id) const { return m_dock->hostForGroup(id); }
QString WorkbenchController::areaForGroup(const QString &id) const { return m_dock->areaForGroup(id); }
QVariantMap WorkbenchController::rootNode(const QString &area, const QString &host) const { return m_dock->rootNode(area, host); }
QStringList WorkbenchController::visibleViews(const QString &gid) const { return m_dock->visibleViews(gid); }
QVariantList WorkbenchController::slotGroups(const QString &sid) const { return m_dock->slotGroups(sid); }
QString WorkbenchController::activeGroup(const QString &sid) const { return m_dock->activeGroup(sid); }
QStringList WorkbenchController::validate() const { return m_dock->validate(); }
bool WorkbenchController::activateGroup(const QString &sid, const QString &gid) { return m_dock->activateGroup(sid, gid); }
bool WorkbenchController::isHidden(const QString &id) const { return m_dock->isHidden(id); }
bool WorkbenchController::isCollapsed(const QString &id) const { return m_dock->isCollapsed(id); }
void WorkbenchController::setCollapsed(const QString &id, bool value) { m_dock->setCollapsed(id, value); }
bool WorkbenchController::hideTool(const QString &id) { return m_dock->hideTool(id); }
bool WorkbenchController::hideGroup(const QString &gid) { return m_dock->hideGroup(gid); }
bool WorkbenchController::hideHost(const QString &host) { return m_dock->hideHost(host); }
bool WorkbenchController::openTool(const QString &id) { return m_dock->openTool(id); }
bool WorkbenchController::moveTool(const QString &id, const QString &target, int index) { return m_dock->moveTool(id, target, index); }
bool WorkbenchController::moveGroup(const QString &id, const QString &target, int index) { return m_dock->moveGroup(id, target, index); }
bool WorkbenchController::mergeGroup(const QString &id, const QString &target) { return m_dock->mergeGroup(id, target); }
bool WorkbenchController::moveToArea(const QString &kind, const QString &id, const QString &area) { return m_dock->moveToArea(kind, id, area); }
bool WorkbenchController::split(const QString &kind, const QString &id, const QString &sid, const QString &edge) { return m_dock->split(kind, id, sid, edge); }
bool WorkbenchController::floatItem(const QString &kind, const QString &id, int x, int y) { return m_dock->floatItem(kind, id, x, y); }
bool WorkbenchController::dockGroup(const QString &gid) { return m_dock->dockGroup(gid); }
bool WorkbenchController::renameGroup(const QString &gid, const QString &title) { return m_dock->renameGroup(gid, title); }
void WorkbenchController::toggleMaximized(const QString &gid) { m_dock->toggleMaximized(gid); }
QString WorkbenchController::maximized(const QString &host) const { return m_dock->maximized(host); }
void WorkbenchController::setMetric(const QString &key, const QVariant &value) { m_dock->setMetric(key, value); }
QVariant WorkbenchController::metric(const QString &key, const QVariant &fallback) const { return m_dock->metric(key, fallback); }
void WorkbenchController::setRatio(const QString &id, double value) { m_dock->setRatio(id, value); }
double WorkbenchController::ratio(const QString &id) const { return m_dock->ratio(id); }
void WorkbenchController::setViewWeight(const QString &id, double value) { m_dock->setViewWeight(id, value); }
double WorkbenchController::viewWeight(const QString &id) const { return m_dock->viewWeight(id); }
QVariantMap WorkbenchController::hostInfo(const QString &id) const { return m_dock->hostInfo(id); }
bool WorkbenchController::hostVisible(const QString &id) const { return m_dock->hostVisible(id); }
void WorkbenchController::setHostGeometry(const QString &id, int x, int y, int width, int height) { m_dock->setHostGeometry(id, x, y, width, height); }
QVariantMap WorkbenchController::snapshot() const { return m_dock->snapshot(); }
bool WorkbenchController::restore(const QVariantMap &value) { return m_dock->restore(value); }
