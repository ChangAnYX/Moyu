#include "DockTree.h"
#include <QJsonArray>
#include <QUuid>
#include <QSet>

namespace DockTree {
QJsonArray without(QJsonArray values, const QString &id) {
    for (qsizetype i = values.size(); i-- > 0;) if (values[i].toString() == id) values.removeAt(i);
    return values;
}
QString firstGroup(const QJsonObject &node) {
    if (node["type"] == "slot") return node["groups"].toArray().first().toString();
    for (const auto &child : node["children"].toArray()) {
        const auto result = firstGroup(child.toObject());
        if (!result.isEmpty()) return result;
    }
    return {};
}
bool walk(QJsonObject &node, const std::function<bool(QJsonObject &)> &edit) {
    if (node.isEmpty()) return false;
    bool found = edit(node);
    if (!found && node["type"] == "split") {
        auto children = node["children"].toArray();
        for (qsizetype i = 0; i < children.size(); ++i) {
            auto child = children[i].toObject();
            found = walk(child, edit) || found;
            children[i] = child;
        }
        node["children"] = children;
    }
    return found;
}
QString groupOf(const QJsonObject &layout, const QString &tool) {
    const auto groups = layout["groups"].toObject();
    for (auto it = groups.begin(); it != groups.end(); ++it)
        if (it.value().toObject()["views"].toArray().contains(tool)) return it.key();
    return {};
}
void setGroup(QJsonObject &layout, const QString &id, const QJsonObject &group) {
    auto groups = layout["groups"].toObject(); groups[id] = group; layout["groups"] = groups;
}
QString areaOf(const QJsonObject &layout, const QString &group) {
    for (const auto &area : {"left", "right", "bottom"}) {
        auto root = layout["roots"].toObject()[area].toObject();
        bool found = walk(root, [&](QJsonObject &node) { return node["groups"].toArray().contains(group); });
        if (found) return QString::fromLatin1(area);
    }
    return {};
}
QString hostOf(const QJsonObject &layout, const QString &group) {
    if (!areaOf(layout, group).isEmpty()) return "main";
    for (const auto &value : layout["floating"].toArray()) {
        const auto host = value.toObject(); auto root = host["root"].toObject();
        if (walk(root, [&](QJsonObject &node) { return node["groups"].toArray().contains(group); })) return host["id"].toString();
    }
    return {};
}
}


namespace DockTree {
QString newId(const QString &prefix) {
    return prefix + "-" + QUuid::createUuid().toString(QUuid::WithoutBraces);
}

QJsonObject makeSlot(const QString &groupId) {
    return {{"type", "slot"}, {"id", newId("slot")}, {"groups", QJsonArray{groupId}}, {"active", groupId}};
}

bool editNodes(QJsonObject &layout, const std::function<bool(QJsonObject &)> &edit) {
    bool found = false; auto roots = layout["roots"].toObject();
    for (const auto &area : {"left", "right", "bottom"}) {
        auto root = roots[area].toObject(); found = walk(root, edit) || found; roots[area] = root;
    }
    layout["roots"] = roots;
    auto hosts = layout["floating"].toArray();
    for (qsizetype i = 0; i < hosts.size(); ++i) {
        auto host = hosts[i].toObject(); auto root = host["root"].toObject();
        found = walk(root, edit) || found; host["root"] = root; hosts[i] = host;
    }
    layout["floating"] = hosts; return found;
}

QJsonObject findSlot(const QJsonObject &layout, const QString &id) {
    auto copy = layout; QJsonObject result;
    editNodes(copy, [&](QJsonObject &node) { if (node["id"] == id && node["type"] == "slot") { result = node; return true; } return false; });
    return result;
}

QString findSlotForGroup(const QJsonObject &layout, const QString &id) {
    auto copy = layout; QString result;
    editNodes(copy, [&](QJsonObject &node) { if (node["groups"].toArray().contains(id)) { result = node["id"].toString(); return true; } return false; });
    return result;
}

void detach(QJsonObject &layout, const QString &id) {
    editNodes(layout, [&](QJsonObject &node) {
        if (node["type"] != "slot") return false;
        node["groups"] = without(node["groups"].toArray(), id); return false;
    });
}

bool insertArea(QJsonObject &layout, const QString &area, const QString &id) {
    if (area != "left" && area != "right" && area != "bottom") return false;
    auto roots = layout["roots"].toObject(); auto root = roots[area].toObject();
    std::function<bool(QJsonObject &)> insert = [&](QJsonObject &node) {
        if (node["type"] != "slot") return false;
        auto groups = node["groups"].toArray(); if (!groups.contains(id)) groups.append(id);
        node["groups"] = groups; node["active"] = id; return true;
    };
    if (root.isEmpty()) root = {{"type", "slot"}, {"id", "slot-" + QUuid::createUuid().toString(QUuid::WithoutBraces)}, {"groups", QJsonArray{id}}, {"active", id}};
    else {
        bool inserted = false;
        walk(root, [&](QJsonObject &node) { if (inserted) return true; inserted = insert(node); return inserted; });
    }
    roots[area] = root; layout["roots"] = roots; return true;
}

void normalize(QJsonObject &layout) {
    auto groups = layout["groups"].toObject();
    for (auto it = groups.begin(); it != groups.end();) {
        if (it.value().toObject()["views"].toArray().isEmpty()) it = groups.erase(it); else ++it;
    }
    layout["groups"] = groups;
    std::function<QJsonObject(QJsonObject)> clean = [&](QJsonObject node) -> QJsonObject {
        if (node.isEmpty()) return {};
        if (node["type"] == "slot") {
            auto list = node["groups"].toArray(); QJsonArray kept;
            for (const auto &g : list) if (groups.contains(g.toString()) && !kept.contains(g)) kept.append(g);
            if (kept.isEmpty()) return {};
            node["groups"] = kept; if (!kept.contains(node["active"])) node["active"] = kept.first();
        } else if (node["type"] == "split") {
            QJsonArray children;
            for (const auto &value : node["children"].toArray()) { auto child = clean(value.toObject()); if (!child.isEmpty()) children.append(child); }
            if (children.isEmpty()) return {}; if (children.size() == 1) return children.first().toObject();
            node["children"] = children;
        }
        return node;
    };
    auto roots = layout["roots"].toObject();
    for (const auto &area : {"left", "right", "bottom"}) roots[area] = clean(roots[area].toObject());
    layout["roots"] = roots; QJsonArray hosts;
    for (const auto &value : layout["floating"].toArray()) {
        auto host = value.toObject(); auto root = clean(host["root"].toObject());
        if (!root.isEmpty()) { host["root"] = root; hosts.append(host); }
    }
    layout["floating"] = hosts;
}

QStringList validateLayout(const QJsonObject &layout, const QStringList &registeredIds) {
    QStringList errors; QSet<QString> nodes, groupsSeen, viewsSeen, hostsSeen;
    const auto groups = layout["groups"].toObject();
    std::function<void(const QJsonObject &, int)> check = [&](const QJsonObject &node, int depth) {
        if (node.isEmpty()) return;
        if (depth > 32) { errors << "Layout nesting exceeds 32"; return; }
        const auto id = node["id"].toString(); if (id.isEmpty() || nodes.contains(id)) errors << "Duplicate/empty node id: " + id;
        nodes.insert(id);
        if (node["type"] == "slot") {
            const auto list = node["groups"].toArray(); if (list.isEmpty()) errors << "Empty slot";
            if (!list.contains(node["active"])) errors << "Active group not in slot";
            for (const auto &value : list) {
                const auto gid = value.toString();
                if (!groups.contains(gid) || groupsSeen.contains(gid)) errors << "Missing/duplicate group: " + gid;
                groupsSeen.insert(gid);
            }
        } else if (node["type"] == "split") {
            if (node["orientation"] != "horizontal" && node["orientation"] != "vertical") errors << "Invalid split orientation";
            const auto children = node["children"].toArray(); if (children.size() != 2) errors << "Split requires two children";
            for (const auto &child : children) check(child.toObject(), depth + 1);
        } else errors << "Unknown node type";
    };
    const auto roots = layout["roots"].toObject();
    for (const auto &area : {"left", "right", "bottom"}) check(roots[area].toObject(), 0);
    for (const auto &value : layout["floating"].toArray()) {
        const auto host = value.toObject(); const auto id = host["id"].toString();
        if (id.isEmpty() || id == "main" || hostsSeen.contains(id)) errors << "Invalid floating host id";
        hostsSeen.insert(id); check(host["root"].toObject(), 0);
    }
    for (auto it = groups.begin(); it != groups.end(); ++it) {
        if (!groupsSeen.contains(it.key())) errors << "Unplaced group: " + it.key();
        const auto g = it.value().toObject(); if (g["id"].toString() != it.key()) errors << "Group id mismatch";
        const auto views = g["views"].toArray(); if (views.isEmpty()) errors << "Empty group: " + it.key();
        for (const auto &value : views) {
            const auto id = value.toString();
            if (!registeredIds.contains(id) || viewsSeen.contains(id)) errors << "Missing/duplicate ToolView: " + id;
            viewsSeen.insert(id);
        }
    }
    for (const auto &id : registeredIds) if (!viewsSeen.contains(id)) errors << "Unplaced ToolView: " + id;
    return errors;
}

}
