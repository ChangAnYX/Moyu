import QtQuick
import "../api/Utils.js" as ApiUtils
import "../presentation/StoryLists.js" as StoryLists

QtObject {
    id: root
    required property var app

    readonly property string personaEntityKey: "personas"

    readonly property string loreEntityKey: "lore_entries"

    readonly property string relationEntityKey: "story_relations"

    property var personaRows: []

    property var loreRows: []

    property var relationRows: []

    property string storyLoadError: ""

    property string storySaveError: ""
    property int revision: 0

    readonly property int characterCount: personaRows.filter(row => row.profile_kind !== "npc").length

    readonly property int loreCount: loreRows.length

    function storyError(error, fallback, notify) {
        console.warn("Story request failed:", error.code, error.message)
        const message = ApiUtils.userMessage(error, fallback, {
            400: qsTr("人物、设定或关系数据无效"),
            404: qsTr("对象已不存在，请刷新后重试"),
            500: qsTr("故事数据暂时无法访问")
        })
        if (notify !== false) app.toastRequested(message)
        return message
    }

    function reloadStory() {
        if (!app.currentProjectId) {
            personaRows = []; loreRows = []; relationRows = []
            app.selectedCharacterId = ""
            storyLoadError = ""
            revision++
            return true
        }
        try {
            const scope = { project_id: app.currentProjectId }
            const filters = [{ field: "is_archive", op: "eq", value: false }]
            const personas = EntityAPI.listAll(personaEntityKey, {
                scope: scope, filters: filters,
                sort: [{ field: "name", order: "asc" }]
            }).rows
            const lore = EntityAPI.listAll(loreEntityKey, {
                scope: scope, filters: filters,
                sort: [{ field: "name", order: "asc" }]
            }).rows
            const relations = EntityAPI.listAll(relationEntityKey, {
                scope: scope, filters: filters,
                sort: [{ field: "label", order: "asc" }]
            }).rows
            personaRows = personas
            loreRows = lore
            relationRows = relations
            if (!personas.some(row => row.id === app.selectedCharacterId))
                app.selectedCharacterId = personas.length ? personas[0].id : ""
            storyLoadError = ""
            storySaveError = ""
            revision++
            return true
        } catch (error) {
            personaRows = []; loreRows = []; relationRows = []
            app.selectedCharacterId = ""
            storyLoadError = storyError(error, qsTr("加载故事设定失败"))
            revision++
            return false
        }
    }

    function storyNodes() {
        return StoryLists.storyNodes(personaRows, loreRows)
    }

    function relationTypes() {
        return StoryLists.relationTypes(relationRows, personaRows, loreRows)
    }

    function importantItems() { return [] }

    function characterById(id) {
        return StoryLists.characterRecord(personaRows, id)
    }

    function characterProgression(id) {
        return StoryTimeline.characterProgression(personaRows.find(row => row.id === id) || ({}),
                                               app.timeline.eventRows, relationRows)
    }

    function characterState(id, point) {
        return StoryTimeline.characterState(personaRows.find(row => row.id === id) || ({}),
                                          app.timeline.eventRows, point || ({}))
    }

    function loreAt(index) { return loreById(loreRows[index]?.id || "") }

    function loreById(id) {
        return StoryLists.loreRecord(loreRows, id)
    }

    function loreState(id, point) {
        return StoryTimeline.loreState(loreRows.find(row => row.id === id) || ({}),
                                      app.timeline.eventRows, point || ({}))
    }

    function relationState(id, point) {
        return StoryTimeline.relationState(relationRows.find(row => row.id === id) || ({}),
                                           app.timeline.eventRows, point || ({}))
    }

    function createNpc(draft) {
        const name = (draft.title || "").trim()
        if (!name || !app.currentProjectId) return ""
        try {
            const created = EntityAPI.create(personaEntityKey, {
                profile_kind: "npc", name: name, role: draft.role || "",
                intro: draft.intro || "", appearance: draft.appearance || ""
            }, { project_id: app.currentProjectId })
            personaRows = personaRows.concat([created])
            revision++
            return created.id
        } catch (error) {
            storySaveError = storyError(error, qsTr("新建临时角色失败"))
            return ""
        }
    }

    function createRelationType(draft) {
        if (!app.currentProjectId || !draft || !storyNodes().some(node => node.id === draft.from
                && node.type === draft.fromType)
                || !storyNodes().some(node => node.id === draft.to
                && node.type === draft.toType)) return ""
        try {
            const created = StoryAPI.createRelation({
                project_id: app.currentProjectId,
                from_kind: draft.fromType, from_id: draft.from,
                to_kind: draft.toType, to_id: draft.to,
                label: draft.label || "", direction: draft.direction || "both",
                note: draft.note || "", initial_active: !!draft.initialActive
            })
            relationRows = relationRows.concat([created])
            storySaveError = ""
            revision++
            return created.id
        } catch (error) {
            storySaveError = storyError(error, qsTr("创建关系失败"))
            return ""
        }
    }

    function promoteNpc(id) {
        if (!id || characterById(id).type !== "npc") return false
        try {
            const updated = EntityAPI.update(personaEntityKey, id,
                { profile_kind: "character" }, { project_id: app.currentProjectId })
            personaRows = personaRows.map(row => row.id === id ? updated : row)
            revision++
            return true
        } catch (error) {
            storySaveError = storyError(error, qsTr("升级人物卡失败"))
            return false
        }
    }

    function updateCharacterField(id, field, value) {
        const columns = { name: "name", role: "role", tags: "tags_text",
            identity: "identity_text", appearance: "appearance", physique: "physique",
            personality: "personality", habits: "habits", speech: "speech",
            background: "background", ability: "ability" }
        const column = columns[field]
        if (!personaRows.some(row => row.id === id) || !column
                || (column === "name" && !String(value).trim())) return false
        try {
            const updated = EntityAPI.update(personaEntityKey, id, { [column]: value },
                                             { project_id: app.currentProjectId })
            personaRows = personaRows.map(row => row.id === id ? updated : row)
            storySaveError = ""
            revision++
            return true
        } catch (error) {
            storySaveError = storyError(error, qsTr("保存人物失败"))
            return false
        }
    }

    function updateLoreField(id, field, value) {
        const columns = { name: "name", category: "category",
            initialState: "initial_state", description: "description",
            rule: "rule_text", limits: "limits_text", examples: "examples",
            authorNotes: "author_notes" }
        const column = columns[field]
        if (!loreRows.some(row => row.id === id) || !column
                || (column === "name" && !String(value).trim())) return false
        try {
            const updated = EntityAPI.update(loreEntityKey, id, { [column]: value },
                                             { project_id: app.currentProjectId })
            loreRows = loreRows.map(row => row.id === id ? updated : row)
            storySaveError = ""
            revision++
            return true
        } catch (error) {
            storySaveError = storyError(error, qsTr("保存设定失败"))
            return false
        }
    }

    function updateRelationField(id, field, value) {
        if (!["label", "direction", "note"].includes(field)) return false
        const old = relationRows.find(row => row.id === id)
        if (!old) return false
        try {
            const updated = StoryAPI.updateRelation(Object.assign({}, old, { [field]: value }))
            relationRows = relationRows.map(row => row.id === id ? updated : row)
            storySaveError = ""
            revision++
            return true
        } catch (error) {
            storySaveError = storyError(error, qsTr("保存关系失败"))
            return false
        }
    }

    function createRecord(kind, values) {
        const name = (values.name || "").trim()
        if (!name) return { ok: false, message: qsTr("名称不能为空") }
        if (!app.currentProjectId)
            return { ok: false, message: qsTr("请先选择项目") }
        const character = kind === "character"
        if (!character && kind !== "lore")
            return { ok: false, message: qsTr("不支持的故事资料类型") }
        try {
            const fields = character
                ? { name: name, profile_kind: "character", role: (values.role || "").trim() }
                : { name: name, category: (values.category || "").trim() }
            const created = EntityAPI.create(character ? personaEntityKey : loreEntityKey,
                fields, { project_id: app.currentProjectId })
            if (character) {
                personaRows = personaRows.concat([created])
                app.selectedCharacterId = created.id
            } else loreRows = loreRows.concat([created])
            storySaveError = ""
            revision++
            return { ok: true, id: created.id, message: "" }
        } catch (error) {
            storySaveError = storyError(error, qsTr("创建故事资料失败"), false)
            return { ok: false, message: storySaveError }
        }
    }

    function removeLore(id) {
        if (!loreRows.some(row => row.id === id))
            return { ok: false, message: qsTr("设定已不存在，请刷新后重试") }
        try {
            StoryAPI.deleteLoreEntry(id)
            loreRows = loreRows.filter(row => row.id !== id)
            relationRows = relationRows.filter(row => row.from_id !== id && row.to_id !== id)
            storySaveError = ""
            revision++
            app.loreRemoved(id)
            return { ok: true, message: "" }
        } catch (error) {
            storySaveError = storyError(error, qsTr("删除设定失败"), false)
            return { ok: false, message: storySaveError }
        }
    }
}
