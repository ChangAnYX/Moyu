#include "ToolRegistry.h"
bool ToolRegistry::registerTool(const QVariantMap &definition, QQmlComponent *component) {
    auto def = definition; const auto id = def.value("id").toString().trimmed();
    if (id.isEmpty() || contains(id)) { emit error("ToolView id must be unique and nonempty: " + id); return false; }
    const auto area = def.value("defaultArea", "left").toString();
    if (!QStringList{"left", "right", "bottom"}.contains(area)) { emit error("Unknown default area: " + area); return false; }
    if (def.value("defaultGroup", id).toString().isEmpty()) { emit error("defaultGroup cannot be empty"); return false; }
    def["id"] = id; def["defaultArea"] = area;
    if (!def.contains("title")) def["title"] = id;
    m_entries.insert(id, {def, component}); m_order << id; emit changed(); return true;
}
QVariantList ToolRegistry::tools() const {
    QVariantList result; for (const auto &id : m_order) result << tool(id); return result;
}
