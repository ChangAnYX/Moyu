function referenceCatalog(project, volumes, chapters, scenes, personas, lore) {
    const entries = []
    function add(id, type, title, text, chapterId) {
        if (String(text || "").trim()) entries.push({ id: id, type: type,
            title: title, text: String(text), chapterId: chapterId || "",
            preview: String(text).replace(/\s+/g, " ").slice(0, 120) })
    }
    add("project:outline", "outline", qsTr("全文大纲"), project.master_outline)
    for (const row of volumes)
        add("volume:" + row.id, "outline", row.title, row.outline_text)
    for (const row1 of chapters) {
        add("chapter:summary:" + row1.id, "outline", row1.title + qsTr(" · 大纲"),
            row1.summary, row1.id)
        add("chapter:body:" + row1.id, "body", row1.title + qsTr(" · 正文"),
            row1.body, row1.id)
    }
    for (const row2 of scenes)
        add("scene:" + row2.id, "scene", row2.title, row2.summary, row2.chapter_id)
    for (const row3 of personas)
        add("persona:" + row3.id, "character", row3.name,
            [row3.summary_text, row3.identity_text, row3.background].filter(Boolean).join("\n\n"))
    for (const row4 of lore)
        add("lore:" + row4.id, "lore", row4.name,
            [row4.description, row4.rule_text, row4.limits_text].filter(Boolean).join("\n\n"))
    return entries
}

function referenceWordCount(rules, choices, selectedIds) {
    const selected = new Set(selectedIds || [])
    return String(rules || "").replace(/\s/g, "").length
        + choices.filter(row => selected.has(row.id))
            .reduce((total, row) => total + String(row.text || "").replace(/\s/g, "").length, 0)
}

function currentObjectReference(context, data) {
    const chapter = data.chapters.find(row => row.id === context.chapterId) || ({})
    if (context.module === "chapter" || context.module === "review")
        return { title: chapter.title || qsTr("未选择章节"), text: chapter.body || "" }
    if (context.module === "outline") {
        if (context.outlineTier === 0)
            return { title: qsTr("全文大纲"), text: data.project.master_outline || "" }
        if (context.outlineTier === 1) {
            const volume = data.volumes.find(row => row.id === context.volumeId) || ({})
            return { title: volume.title || qsTr("未选择卷"), text: volume.outline_text || "" }
        }
        return { title: chapter.title || qsTr("未选择章节"), text: chapter.summary || "" }
    }
    if (context.module === "setting") {
        if (context.settingTab === 0) {
            const lore = data.lore.find(row => row.id === context.loreId) || ({})
            return { title: lore.name || qsTr("世界设定"),
                text: [lore.description, lore.rule_text, lore.limits_text].filter(Boolean).join("\n\n") }
        }
        if (context.settingTab === 1) {
            const person = data.personas.find(row => row.id === context.characterId) || ({})
            return { title: person.name || qsTr("人物设定"),
                text: [person.summary_text, person.identity_text, person.background]
                    .filter(Boolean).join("\n\n") }
        }
        return { title: qsTr("人物关系"), text: "" }
    }
    if (context.module === "ideas")
        return { title: qsTr("灵感收件箱"), text: "" }
    return { title: data.project.title || qsTr("未选择项目"),
        text: data.project.synopsis || data.project.master_outline || "" }
}

function dashboardData(peopleRows, orderedChapters, events, relations,
                       chapterCast, scenes, volumes) {
    const people = peopleRows.map(row => ({
        id: row.id, title: row.name, role: row.role || "",
        type: row.profile_kind, color: row.color || ""
    }))
    const chapters = orderedChapters.map((row, index) => {
        const chapterEvents = events.filter(event => event.chapter_id === row.id)
            .map(event => {
                const subjects = []
                for (const effect of event.effects || []) {
                    if (["character", "knowledge", "death"].includes(effect.type))
                        subjects.push(effect.targetId)
                    if (effect.type === "relation") {
                        const relation = relations.find(item => item.id === effect.targetId)
                        if (relation?.from_kind === "character") subjects.push(relation.from_id)
                        if (relation?.to_kind === "character") subjects.push(relation.to_id)
                    }
                }
                return Object.assign({}, event, { subjectIds: [...new Set(subjects)] })
            })
        const changedIds = []
        const seenIds = new Set()
        const effects = []
        for (const event of chapterEvents) {
            for (const id of event.subjectIds) {
                if (!seenIds.has(id)) {
                    seenIds.add(id)
                    changedIds.push(id)
                }
            }
            for (const effect of event.effects || []) effects.push(effect)
        }
        return {
            id: row.id, number: index + 1, title: row.title,
            castIds: chapterCast.filter(link => link.chapter_id === row.id)
                .map(link => link.persona_id),
            events: chapterEvents, changedIds: changedIds,
            relations: effects.filter(effect => effect.type === "relation").length,
            lore: effects.filter(effect => effect.type === "lore").length,
            compound: chapterEvents.filter(event => (event.effects || []).length > 1).length,
            crossing: changedIds.length > 1
        }
    })
    return {
        chapters: chapters, people: people,
        npcCount: peopleRows.filter(row => row.profile_kind === "npc").length,
        sceneCount: scenes.length, eventCount: events.length,
        crossingCount: chapters.filter(row => row.crossing).length,
        volumeCount: volumes.length,
        changedChapters: chapters.filter(row => row.events.length > 0).length
    }
}
