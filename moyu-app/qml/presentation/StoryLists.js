function loreCategoryCounts(rows) {
    const counts = { [qsTr("全部")]: rows.length }
    for (const row of rows) {
        const category = row.category || qsTr("未分类")
        counts[category] = (counts[category] || 0) + 1
    }
    return counts
}

function storyNodes(personas, lore) {
    return personas.map(row => ({ key: "character:" + row.id,
        id: row.id, title: row.name, type: "character",
        profileKind: row.profile_kind, color: row.color || "" }))
        .concat(lore.map(row => ({ key: "lore:" + row.id,
            id: row.id, title: row.name, type: "lore", color: "" })))
}

function relationTypes(relations, personas, lore) {
    function name(kind, id) {
        const row = (kind === "lore" ? lore : personas).find(item => item.id === id)
        return row?.name || id
    }
    return relations.map(row => Object.assign({}, row, {
        from: row.from_id, fromType: row.from_kind,
        to: row.to_id, toType: row.to_kind,
        fromName: name(row.from_kind, row.from_id),
        toName: name(row.to_kind, row.to_id),
        initialActive: row.initial_active,
        status: row.initial_active ? qsTr("已建立") : qsTr("未建立")
    }))
}

function characterRecord(rows, id) {
    const row = rows.find(item => item.id === id)
    return row ? Object.assign({}, row, { title: row.name,
        type: row.profile_kind, tags: row.tags_text,
        identity: row.identity_text, summary: row.summary_text }) : ({})
}

function loreRecord(rows, id) {
    const row = rows.find(item => item.id === id)
    return row ? Object.assign({}, row, { title: row.name,
        subtitle: row.category, body: row.description,
        initialState: row.initial_state, rule: row.rule_text,
        limits: row.limits_text, authorNotes: row.author_notes }) : ({})
}

function filteredCharacters(rows, search) {
    const needle = (search || "").toLocaleLowerCase()
    return rows.filter(row => row.profile_kind !== "npc"
        && (!needle || (row.name + " " + (row.role || "") + " " + (row.tags_text || ""))
            .toLocaleLowerCase().includes(needle)))
        .map(row => ({ itemId: row.id, title: row.name, subtitle: row.role,
            accentColor: row.color || "#4f8592", record: characterRecord(rows, row.id) }))
}

function filteredLore(rows, search, category) {
    const needle = (search || "").toLocaleLowerCase()
    return rows.filter(row => (!category || category === qsTr("全部")
        || row.category === category)
        && (!needle || (row.name + " " + (row.category || "") + " "
            + (row.description || ""))
            .toLocaleLowerCase().includes(needle)))
        .map(row => ({ itemId: row.id, title: row.name,
            subtitle: row.category, body: row.description,
            record: loreRecord(rows, row.id) }))
}
