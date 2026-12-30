#include "DockLayout.h"
#include "DockTree.h"
#include "../core/ToolRegistry.h"
#include <QJsonArray>
#include <QSet>
#include <QCursor>
#include <algorithm>
#include <cmath>
using namespace DockTree;
DockLayout::DockLayout(ToolRegistry *registry, QObject *parent) : QObject(parent), m_registry(registry) {}
QVariantMap DockLayout::tool(const QString &id) const { return m_registry->tool(id); }
bool DockLayout::fail(const QString &message) { m_lastError = message; emit errorChanged(); return false; }
void DockLayout::changed() { ++m_stateRevision; emit stateChanged(); }
QStringList DockLayout::floatingIds() const {
    QStringList result;
    for (const auto &host : m_layout["floating"].toArray()) result << host.toObject()["id"].toString();
    return result;
}

QVariantMap DockLayout::group(const QString &id) const {
    return m_layout["groups"].toObject()[id].toObject().toVariantMap();
}

void DockLayout::initialize() {
    if (m_initialized) return;
    QJsonObject roots{{"left", QJsonObject{}}, {"right", QJsonObject{}}, {"bottom", QJsonObject{}}};
    QJsonObject next{{"roots", roots}, {"groups", QJsonObject{}}, {"floating", QJsonArray{}}, {"lastDock", QJsonObject{}}};
    QJsonArray hidden; QJsonObject collapsed;
    auto ordered = m_registry->ids();
    std::stable_sort(ordered.begin(), ordered.end(), [&](const QString &a, const QString &b) {
        return tool(a).value("defaultOrder", 0).toInt() < tool(b).value("defaultOrder", 0).toInt();
    });
    for (const auto &id : ordered) {
        const auto def = tool(id);
        const auto gid = def.value("defaultGroup", id).toString();
        auto g = next["groups"].toObject()[gid].toObject();
        if (g.isEmpty()) {
            g = {{"id", gid}, {"title", def.value("groupTitle", def["title"]).toString()},
                 {"icon", def.value("groupIcon", def.value("icon")).toString()}, {"views", QJsonArray{}}};
            setGroup(next, gid, g); insertArea(next, def.value("defaultArea").toString(), gid);
        }
        auto views = g["views"].toArray(); views.append(id); g["views"] = views; setGroup(next, gid, g);
        if (!def.value("defaultVisible", true).toBool()) hidden.append(id);
        collapsed[id] = def.value("defaultCollapsed", false).toBool();
    }
    editNodes(next, [](QJsonObject &node) {
        if (node["type"] == "slot") node["active"] = node["groups"].toArray().first();
        return false;
    });
    m_state = {{"hidden", hidden}, {"collapsed", collapsed}, {"ratios", QJsonObject{}},
               {"weights", QJsonObject{}}, {"maximized", QJsonObject{}},
               {"metrics", QJsonObject{{"leftWidth", 280}, {"rightWidth", 270}, {"bottomHeight", 220},
                   {"bottomSpan", "centerRight"}, {"iconLabels", false}, {"leftVisible", true},
                   {"rightVisible", true}, {"bottomVisible", true}}}};
    m_initialized = true; commit(next, "initialize");
    m_defaults = QJsonObject::fromVariantMap(snapshot());
}

void DockLayout::resetLayout() { if (!m_defaults.isEmpty()) restore(m_defaults.toVariantMap()); }

QString DockLayout::groupForTool(const QString &id) const { return groupOf(m_layout, id); }

QString DockLayout::slotForGroup(const QString &id) const { return findSlotForGroup(m_layout, id); }

QString DockLayout::hostForGroup(const QString &id) const { return hostOf(m_layout, id); }

QString DockLayout::areaForGroup(const QString &id) const { return areaOf(m_layout, id); }

QVariantMap DockLayout::rootNode(const QString &area, const QString &host) const {
    if (host == "main") return m_layout["roots"].toObject()[area].toObject().toVariantMap();
    return hostInfo(host).value("root").toMap();
}

QStringList DockLayout::visibleViews(const QString &gid) const {
    QStringList result;
    for (const auto &v : m_layout["groups"].toObject()[gid].toObject()["views"].toArray())
        if (!isHidden(v.toString())) result << v.toString();
    return result;
}

QVariantList DockLayout::slotGroups(const QString &sid) const {
    QVariantList result;
    for (const auto &g : findSlot(m_layout, sid)["groups"].toArray())
        if (!visibleViews(g.toString()).isEmpty()) result << group(g.toString());
    return result;
}

QString DockLayout::activeGroup(const QString &sid) const {
    const auto slot = findSlot(m_layout, sid); const auto groups = slotGroups(sid);
    for (const auto &g : groups) if (g.toMap()["id"].toString() == slot["active"].toString()) return slot["active"].toString();
    return groups.isEmpty() ? QString{} : groups.first().toMap()["id"].toString();
}

QStringList DockLayout::validate() const { return validateLayout(m_layout, m_registry->ids()); }

bool DockLayout::commit(QJsonObject next, const QString &operation) {
    normalize(next); const auto errors = validateLayout(next, m_registry->ids()); if (!errors.isEmpty()) return fail(errors.join("; "));
    const auto ids = floatingIds(); emit aboutToChange(); m_layout = next; m_state["maximized"] = QJsonObject{};
    if (!m_lastError.isEmpty()) { m_lastError.clear(); emit errorChanged(); }
    emit layoutChanged(); if (ids != floatingIds()) emit floatingIdsChanged(); changed(); emit operationCommitted(operation); return true;
}

bool DockLayout::activateGroup(const QString &sid, const QString &gid) {
    auto next = m_layout;
    if (!findSlot(next, sid)["groups"].toArray().contains(gid)) return fail("Group does not belong to slot");
    editNodes(next, [&](QJsonObject &node) { if (node["id"] != sid) return false; node["active"] = gid; return true; });
    return commit(next, "activateGroup");
}

bool DockLayout::isHidden(const QString &id) const { return m_state["hidden"].toArray().contains(id); }

bool DockLayout::isCollapsed(const QString &id) const { return m_state["collapsed"].toObject()[id].toBool(); }

void DockLayout::setCollapsed(const QString &id, bool value) {
    if (!m_registry->contains(id)) return; auto map = m_state["collapsed"].toObject(); map[id] = value; m_state["collapsed"] = map; changed();
}

bool DockLayout::hideTool(const QString &id) {
    if (!m_registry->contains(id)) return fail("Unknown ToolView");
    if (!tool(id).value("closable", true).toBool()) return fail("ToolView cannot be hidden");
    auto hidden = m_state["hidden"].toArray(); if (!hidden.contains(id)) hidden.append(id); m_state["hidden"] = hidden;
    return commit(m_layout, "hideTool");
}

bool DockLayout::hideGroup(const QString &gid) {
    if (group(gid).isEmpty()) return fail("Unknown group");
    for (const auto &id : visibleViews(gid)) if (!tool(id).value("closable", true).toBool()) return fail("Group contains nonclosable ToolView");
    auto hidden = m_state["hidden"].toArray();
    for (const auto &id : visibleViews(gid)) if (!hidden.contains(id)) hidden.append(id);
    m_state["hidden"] = hidden; return commit(m_layout, "hideGroup");
}

bool DockLayout::hideHost(const QString &host) {
    QStringList ids;
    for (const auto &id : m_registry->ids()) if (hostForGroup(groupForTool(id)) == host && !isHidden(id)) {
        if (!tool(id).value("closable", true).toBool()) return fail("Host contains nonclosable ToolView"); ids << id;
    }
    auto hidden = m_state["hidden"].toArray(); for (const auto &id : ids) hidden.append(id);
    m_state["hidden"] = hidden; return commit(m_layout, "hideHost");
}

bool DockLayout::openTool(const QString &id) {
    if (!m_registry->contains(id)) return fail("Unknown ToolView");
    m_state["hidden"] = without(m_state["hidden"].toArray(), id);
    const auto gid = groupForTool(id); const auto area = areaForGroup(gid);
    if (!area.isEmpty()) { auto metrics = m_state["metrics"].toObject(); metrics[area + "Visible"] = true; m_state["metrics"] = metrics; }
    return activateGroup(slotForGroup(gid), gid);
}

QString DockLayout::extractGroup(QJsonObject &next, const QString &kind, const QString &id) {
    if (kind == "group") {
        if (next["groups"].toObject().contains(id)) {
            for (const auto &v : next["groups"].toObject()[id].toObject()["views"].toArray())
                if (!tool(v.toString()).value("movable", true).toBool()) return {};
            return id;
        }
        return {};
    }
    if (kind != "view" || !m_registry->contains(id) || !tool(id).value("movable", true).toBool()) return {};
    const auto source = groupOf(next, id); auto g = next["groups"].toObject()[source].toObject();
    if (g["views"].toArray().size() == 1) return source;
    g["views"] = without(g["views"].toArray(), id); setGroup(next, source, g);
    const auto gid = newId("group"); const auto def = tool(id);
    setGroup(next, gid, {{"id", gid}, {"title", def["title"].toString()}, {"icon", def["icon"].toString()}, {"views", QJsonArray{id}}});
    return gid;
}

bool DockLayout::moveTool(const QString &id, const QString &target, int index) {
    if (!m_registry->contains(id) || group(target).isEmpty()) return fail("Unknown move source or target");
    if (!tool(id).value("movable", true).toBool()) return fail("ToolView cannot be moved");
    auto next = m_layout; const auto source = groupOf(next, id); auto src = next["groups"].toObject()[source].toObject();
    src["views"] = without(src["views"].toArray(), id); setGroup(next, source, src);
    auto dst = next["groups"].toObject()[target].toObject(); auto views = dst["views"].toArray();
    views.insert(index < 0 ? views.size() : std::clamp(index, 0, int(views.size())), id); dst["views"] = views; setGroup(next, target, dst);
    return commit(next, "moveTool");
}

bool DockLayout::moveGroup(const QString &id, const QString &target, int index) {
    auto next = m_layout; if (extractGroup(next, "group", id).isEmpty() || findSlot(next, target).isEmpty()) return fail("Invalid group move");
    detach(next, id);
    editNodes(next, [&](QJsonObject &node) {
        if (node["id"] != target) return false; auto list = node["groups"].toArray();
        list.insert(index < 0 ? list.size() : std::clamp(index, 0, int(list.size())), id); node["groups"] = list; node["active"] = id; return true;
    });
    return commit(next, "moveGroup");
}

bool DockLayout::mergeGroup(const QString &id, const QString &target) {
    if (id == target) return false;
    auto next = m_layout; if (extractGroup(next, "group", id).isEmpty() || group(target).isEmpty()) return fail("Invalid group merge");
    auto groups = next["groups"].toObject(); auto dst = groups[target].toObject(); auto views = dst["views"].toArray();
    for (const auto &v : groups[id].toObject()["views"].toArray()) views.append(v);
    dst["views"] = views; groups[target] = dst; groups.remove(id); next["groups"] = groups;
    return commit(next, "mergeGroup");
}

bool DockLayout::moveToArea(const QString &kind, const QString &id, const QString &area) {
    if (area != "left" && area != "right" && area != "bottom") return fail("Invalid dock area");
    auto next = m_layout; auto gid = extractGroup(next, kind, id); if (gid.isEmpty()) return fail("Item cannot be moved");
    detach(next, gid); normalize(next); insertArea(next, area, gid);
    auto metrics = m_state["metrics"].toObject(); metrics[area + "Visible"] = true; m_state["metrics"] = metrics;
    return commit(next, "moveToArea");
}

bool DockLayout::split(const QString &kind, const QString &id, const QString &sid, const QString &edge) {
    if (edge != "left" && edge != "right" && edge != "top" && edge != "bottom") return fail("Invalid split edge");
    auto next = m_layout; if (findSlot(next, sid).isEmpty()) return fail("Invalid split target");
    const auto gid = extractGroup(next, kind, id); if (gid.isEmpty()) return fail("Item cannot be split");
    detach(next, gid);
    if (findSlot(next, sid)["groups"].toArray().isEmpty()) return fail("Cannot split the only group onto itself");
    const auto added = makeSlot(gid);
    editNodes(next, [&](QJsonObject &node) {
        if (node["id"] != sid) return false;
        const auto old = node; const bool before = edge == "left" || edge == "top";
        node = {{"type", "split"}, {"id", newId("split")}, {"orientation", edge == "left" || edge == "right" ? "horizontal" : "vertical"},
                {"children", before ? QJsonArray{added, old} : QJsonArray{old, added}}}; return true;
    });
    return commit(next, "split");
}

QString DockLayout::defaultArea(const QJsonObject &layout, const QString &gid) const {
    const auto views = layout["groups"].toObject()[gid].toObject()["views"].toArray();
    return views.isEmpty() ? "left" : tool(views.first().toString()).value("defaultArea", "left").toString();
}

void DockLayout::rememberDock(QJsonObject &next, const QString &gid) {
    const auto area = areaOf(next, gid); if (area.isEmpty()) return;
    auto history = next["lastDock"].toObject(); history[gid] = QJsonObject{{"area", area}, {"slot", findSlotForGroup(next, gid)}}; next["lastDock"] = history;
}

bool DockLayout::floatItem(const QString &kind, const QString &id, int x, int y) {
    auto next = m_layout; const auto gid = extractGroup(next, kind, id); if (gid.isEmpty()) return fail("Item cannot float");
    for (const auto &v : next["groups"].toObject()[gid].toObject()["views"].toArray())
        if (!tool(v.toString()).value("floatable", true).toBool()) return fail("ToolView cannot float");
    if (kind == "view" && areaOf(next, gid).isEmpty()) {
        const auto sourceArea = areaOf(m_layout, groupForTool(id));
        if (!sourceArea.isEmpty()) {
            auto history = next["lastDock"].toObject(); history[gid] = QJsonObject{{"area", sourceArea}, {"slot", slotForGroup(groupForTool(id))}}; next["lastDock"] = history;
        }
    } else rememberDock(next, gid);
    detach(next, gid); auto hosts = next["floating"].toArray();
    const auto pos = QCursor::pos();
    hosts.append(QJsonObject{{"id", newId("float")}, {"x", x < 0 ? pos.x() - 50 : x}, {"y", y < 0 ? pos.y() - 15 : y},
                             {"width", 460}, {"height", 520}, {"root", makeSlot(gid)}});
    next["floating"] = hosts; return commit(next, "floatItem");
}

bool DockLayout::dockGroup(const QString &gid) {
    if (group(gid).isEmpty()) return fail("Unknown group");
    const auto history = m_layout["lastDock"].toObject()[gid].toObject();
    const auto sid = history["slot"].toString();
    if (!sid.isEmpty() && !findSlot(m_layout, sid).isEmpty() && hostOf(m_layout, firstGroup(findSlot(m_layout, sid))) == "main") return moveGroup(gid, sid);
    return moveToArea("group", gid, history["area"].toString(defaultArea(m_layout, gid)));
}

bool DockLayout::renameGroup(const QString &gid, const QString &title) {
    if (title.trimmed().isEmpty() || group(gid).isEmpty()) return fail("Invalid group title");
    auto next = m_layout; auto g = next["groups"].toObject()[gid].toObject(); g["title"] = title.trimmed(); setGroup(next, gid, g); return commit(next, "renameGroup");
}

void DockLayout::toggleMaximized(const QString &gid) {
    const auto host = hostForGroup(gid); if (host.isEmpty()) return;
    auto map = m_state["maximized"].toObject(); map[host] = map[host] == gid ? QString{} : gid;
    emit aboutToChange(); m_state["maximized"] = map; changed();
}

QString DockLayout::maximized(const QString &host) const { return m_state["maximized"].toObject()[host].toString(); }

void DockLayout::setMetric(const QString &key, const QVariant &value) {
    static const QStringList allowed{"leftWidth", "rightWidth", "bottomHeight", "bottomSpan", "iconLabels", "leftVisible", "rightVisible", "bottomVisible"};
    if (!allowed.contains(key)) return;
    QJsonValue v = QJsonValue::fromVariant(value);
    if (key.endsWith("Width") || key.endsWith("Height")) v = std::clamp(value.toDouble(), 100.0, 2400.0);
    if (key == "bottomSpan" && !QStringList{"center", "centerRight", "leftCenter", "full"}.contains(value.toString())) return;
    auto map = m_state["metrics"].toObject(); if (map[key] == v) return; map[key] = v; m_state["metrics"] = map; changed();
}

QVariant DockLayout::metric(const QString &key, const QVariant &fallback) const {
    const auto map = m_state["metrics"].toObject(); return map.contains(key) ? map[key].toVariant() : fallback;
}

void DockLayout::setRatio(const QString &id, double value) {
    if (!std::isfinite(value)) return; auto map = m_state["ratios"].toObject(); map[id] = std::clamp(value, 0.08, 0.92); m_state["ratios"] = map; changed();
}

double DockLayout::ratio(const QString &id) const { return m_state["ratios"].toObject()[id].toDouble(0.5); }

void DockLayout::setViewWeight(const QString &id, double value) {
    if (!m_registry->contains(id) || !std::isfinite(value)) return;
    auto map = m_state["weights"].toObject(); map[id] = std::clamp(value, 0.1, 100.0); m_state["weights"] = map; changed();
}

double DockLayout::viewWeight(const QString &id) const { return m_state["weights"].toObject()[id].toDouble(1.0); }

QVariantMap DockLayout::hostInfo(const QString &id) const {
    for (const auto &value : m_layout["floating"].toArray()) if (value.toObject()["id"] == id) return value.toObject().toVariantMap();
    return {};
}

bool DockLayout::hostVisible(const QString &id) const {
    for (const auto &toolId : m_registry->ids()) if (!isHidden(toolId) && hostForGroup(groupForTool(toolId)) == id) return true;
    return false;
}

void DockLayout::setHostGeometry(const QString &id, int x, int y, int width, int height) {
    auto hosts = m_layout["floating"].toArray();
    for (qsizetype i = 0; i < hosts.size(); ++i) {
        auto h = hosts[i].toObject(); if (h["id"] != id) continue;
        if (h["x"].toInt() == x && h["y"].toInt() == y && h["width"].toInt() == width && h["height"].toInt() == height) return;
        h["x"] = x; h["y"] = y; h["width"] = std::max(240, width); h["height"] = std::max(180, height); hosts[i] = h;
        m_layout["floating"] = hosts; return;
    }
}

QVariantMap DockLayout::snapshot() const { return {{"version", 1}, {"layout", m_layout.toVariantMap()}, {"state", m_state.toVariantMap()}}; }

bool DockLayout::restore(const QVariantMap &value) {
    if (value.value("version").toInt() != 1 || !value.value("layout").canConvert<QVariantMap>()) return fail("Unsupported or invalid layout version");
    auto next = QJsonObject::fromVariantMap(value["layout"].toMap());
    if (!next["groups"].isObject() || !next["roots"].isObject() || !next["floating"].isArray()) return fail("Malformed layout snapshot");
    auto groups = next["groups"].toObject(); QSet<QString> known;
    for (auto it = groups.begin(); it != groups.end(); ++it) {
        auto g = it.value().toObject(); QJsonArray views;
        for (const auto &v : g["views"].toArray()) if (m_registry->contains(v.toString()) && !known.contains(v.toString())) { views.append(v); known.insert(v.toString()); }
        g["views"] = views; it.value() = g;
    }
    next["groups"] = groups; normalize(next);
    for (const auto &id : m_registry->ids()) if (!known.contains(id)) {
        const auto def = tool(id); const auto gid = newId("restored");
        setGroup(next, gid, {{"id", gid}, {"title", def["title"].toString()}, {"icon", def["icon"].toString()}, {"views", QJsonArray{id}}});
        insertArea(next, def.value("defaultArea").toString(), gid);
    }
    const auto errors = validateLayout(next, m_registry->ids()); if (!errors.isEmpty()) return fail(errors.join("; "));
    auto state = QJsonObject::fromVariantMap(value["state"].toMap());
    if (!state["metrics"].isObject()) state["metrics"] = m_state["metrics"];
    state["maximized"] = QJsonObject{}; m_state = state;
    return commit(next, "restore");
}
