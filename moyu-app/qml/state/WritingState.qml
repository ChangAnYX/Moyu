import QtQuick
import "../api/Utils.js" as ApiUtils

QtObject {
    id: root
    required property var app

    readonly property string volumeEntityKey: "volumes"

    readonly property string chapterEntityKey: "chapters"

    readonly property string sceneEntityKey: "scenes"

    readonly property string beatEntityKey: "scene_beats"

    readonly property string interactionEntityKey: "scene_interactions"

    property var volumeRows: []

    property var chapterRows: []

    property var sceneRows: []

    property var beatRows: []

    property var interactionRows: []

    property var chapterCastRows: []

    property var sceneCastRows: []

    property var interactionRelationRows: []

    property string writingLoadError: ""

    property string writingSaveError: ""
    property int revision: 0


    readonly property string chapterTitle: chapterById(app.selectedChapterId).title || ""

    readonly property string chapterBody: chapterById(app.selectedChapterId).body || ""

    readonly property string chapterStatus: chapterById(app.selectedChapterId).status_code || ""

    readonly property int chapterCount: chapterRows.length

    readonly property int reviewCount: chapterRows.filter(row => row.status_code === qsTr("待审阅")).length

    readonly property int draftCount: chapterRows.filter(row => row.status_code === qsTr("草稿")).length

    readonly property int finalCount: chapterRows.filter(row => row.status_code === qsTr("已定稿")).length

    readonly property int currentChapterNumber: chapterById(app.selectedChapterId).number || 0

    readonly property int currentChapterWords: chapterBody.replace(/\s/g, "").length

    readonly property int totalWords: chapterRows.reduce((count, row) => count + (row.body || "").replace(/\s/g, "").length, 0)


    function writingError(error, fallback, notify) {
        console.warn("Writing request failed:", error.code, error.message)
        const message = ApiUtils.userMessage(error, fallback, {
            400: qsTr("输入无效或所属项目不一致"),
            404: qsTr("内容已不存在，请刷新后重试"),
            500: qsTr("写作数据暂时无法访问")
        })
        if (notify !== false) app.toastRequested(message)
        return message
    }

    function reloadWriting() {
        if (!app.currentProjectId) {
            volumeRows = []; chapterRows = []; sceneRows = []
            beatRows = []; interactionRows = []
            chapterCastRows = []; sceneCastRows = []; interactionRelationRows = []
            app.selectedChapterId = ""
            writingLoadError = ""
            revision++
            return true
        }
        try {
            const scope = { project_id: app.currentProjectId }
            const active = [{ field: "is_archive", op: "eq", value: false }]
            const volumes = EntityAPI.listAll(volumeEntityKey, {
                scope: scope, filters: active,
                sort: [{ field: "sort_order", order: "asc" }]
            }).rows
            const chapters = EntityAPI.listAll(chapterEntityKey, {
                scope: scope, filters: active,
                sort: [{ field: "sort_order", order: "asc" }]
            }).rows
            const scenes = EntityAPI.listAll(sceneEntityKey, {
                scope: scope, filters: active,
                sort: [{ field: "sort_order", order: "asc" }]
            }).rows
            const beats = EntityAPI.listAll(beatEntityKey, {
                scope: scope, filters: active,
                sort: [{ field: "sort_order", order: "asc" }]
            }).rows
            const interactions = EntityAPI.listAll(interactionEntityKey, {
                scope: scope, filters: active,
                sort: [{ field: "sort_order", order: "asc" }]
            }).rows
            const links = WritingAPI.projectLinks(app.currentProjectId)
            volumeRows = volumes
            chapterRows = chapters
            sceneRows = scenes
            beatRows = beats
            interactionRows = interactions
            chapterCastRows = links.chapterCast || []
            sceneCastRows = links.sceneCast || []
            interactionRelationRows = links.interactionRelations || []
            if (!chapters.some(row => row.id === app.selectedChapterId))
                app.selectedChapterId = chapters.length ? chapters[0].id : ""
            writingLoadError = ""
            writingSaveError = ""
            revision++
            return true
        } catch (error) {
            volumeRows = []; chapterRows = []; sceneRows = []
            beatRows = []; interactionRows = []
            chapterCastRows = []; sceneCastRows = []; interactionRelationRows = []
            app.selectedChapterId = ""
            writingLoadError = writingError(error, qsTr("加载写作内容失败"))
            revision++
            return false
        }
    }

    function volumes() {
        return volumeRows.map(row => ({ itemId: row.id, title: row.title,
                                        record: row }))
    }

    function volumeAt(index) { return volumeById(volumeRows[index]?.id || "") }

    function volumeById(id) {
        const row = volumeRows.find(item => item.id === id)
        return row ? Object.assign({}, row, { body: row.outline_text || "" }) : ({})
    }

    function orderedChapters() {
        const ranks = new Map(volumeRows.map((row, index) => [row.id, index]))
        return chapterRows.slice().sort((a, b) =>
            (ranks.get(a.volume_id) ?? 999999) - (ranks.get(b.volume_id) ?? 999999)
            || a.sort_order - b.sort_order || a.id.localeCompare(b.id))
    }

    function chapterById(id) {
        const row = chapterRows.find(item => item.id === id)
        if (!row) return ({})
        const number = orderedChapters().findIndex(item => item.id === id) + 1
        const castIds = chapterCastRows.filter(link => link.chapter_id === id)
                                       .map(link => link.persona_id)
        return Object.assign({}, row, {
            number: number, volumeId: row.volume_id, beats: row.beats_text,
            castIds: castIds, cast: castIds.map(id => app.story.characterById(id).title || id).join("、")
        })
    }

    function chapterAt(index) { return chapterById(orderedChapters()[index]?.id || "") }

    function chapters() {
        return orderedChapters().map(row => {
            const record = chapterById(row.id)
            return { itemId: row.id, title: row.title,
                     volume: volumeById(row.volume_id).title || "",
                     subtitle: volumeById(row.volume_id).title || "",
                     status: row.status_code || qsTr("草稿"),
                     number: record.number, record: record }
        })
    }

    function scenesForChapter(chapterId) {
        return sceneRows.filter(row => row.chapter_id === chapterId).map(row =>
            Object.assign({}, row, {
                castIds: sceneCastRows.filter(link => link.scene_id === row.id)
                                     .map(link => link.persona_id),
                beats: beatRows.filter(beat => beat.scene_id === row.id),
                interactions: interactionRows.filter(item => item.scene_id === row.id)
                    .map(item => Object.assign({}, item, {
                        relationIds: interactionRelationRows
                            .filter(link => link.interaction_id === item.id)
                            .map(link => link.relation_id)
                    }))
            }))
    }

    function sceneCastChoices(chapterId, sceneId) {
        if (!sceneRows.some(row => row.id === sceneId && row.chapter_id === chapterId)) return []
        return app.story.personaRows.map(row => ({ id: row.id, title: row.name,
                                        type: row.profile_kind }))
    }

    function addBeat(chapterId, sceneId) {
        if (!sceneRows.some(row => row.id === sceneId && row.chapter_id === chapterId)) return ""
        try {
            const row = WritingAPI.createBeat(sceneId, "")
            beatRows = beatRows.concat([row])
            writingSaveError = ""
            revision++
            return row.id
        } catch (error) {
            writingSaveError = writingError(error, qsTr("添加节拍失败"))
            return ""
        }
    }

    function addInteraction(chapterId, sceneId) {
        if (!sceneRows.some(row => row.id === sceneId && row.chapter_id === chapterId)) return ""
        try {
            const row = WritingAPI.createInteraction(sceneId, "")
            interactionRows = interactionRows.concat([row])
            writingSaveError = ""
            revision++
            return row.id
        } catch (error) {
            writingSaveError = writingError(error, qsTr("添加互动失败"))
            return ""
        }
    }

    function addScene(chapterId) {
        if (!chapterRows.some(row => row.id === chapterId)) return ""
        try {
            const row = WritingAPI.createScene(chapterId, qsTr("新场景"))
            sceneRows = sceneRows.concat([row])
            writingSaveError = ""
            revision++
            return row.id
        } catch (error) {
            writingSaveError = writingError(error, qsTr("添加场景失败"))
            return ""
        }
    }

    function moveChapter(chapterId, volumeId, anchorId, after) {
        if (!chapterRows.some(row => row.id === chapterId)
                || !volumeRows.some(row => row.id === volumeId)) return false
        const next = orderedChapters().filter(row => row.id !== chapterId)
        const source = chapterRows.find(row => row.id === chapterId)
        const anchor = next.findIndex(row => row.id === anchorId)
        const firstInVolume = next.findIndex(row => row.volume_id === volumeId)
        const insertion = anchor >= 0 ? anchor + (after ? 1 : 0)
            : firstInVolume >= 0 ? firstInVolume : next.length
        next.splice(insertion, 0, Object.assign({}, source, { volume_id: volumeId }))
        try {
            WritingAPI.applyChapterOrder(app.currentProjectId,
                next.map(row => ({ chapter_id: row.id, volume_id: row.volume_id })))
            return reloadWriting()
        } catch (error) {
            writingSaveError = writingError(error, qsTr("移动章节失败"))
            return false
        }
    }

    function removeBeat(chapterId, sceneId, beatId) {
        if (!beatRows.some(row => row.id === beatId && row.scene_id === sceneId
                               && row.chapter_id === chapterId)) return false
        try {
            WritingAPI.deleteBeat(beatId)
            beatRows = beatRows.filter(row => row.id !== beatId)
            writingSaveError = ""
            revision++
            return true
        } catch (error) {
            writingSaveError = writingError(error, qsTr("移除节拍失败"))
            return false
        }
    }

    function removeInteraction(chapterId, sceneId, id) {
        if (!interactionRows.some(row => row.id === id && row.scene_id === sceneId
                                      && row.chapter_id === chapterId)) return false
        try {
            WritingAPI.deleteInteraction(id)
            interactionRows = interactionRows.filter(row => row.id !== id)
            writingSaveError = ""
            revision++
            return true
        } catch (error) {
            writingSaveError = writingError(error, qsTr("移除互动失败"))
            return false
        }
    }

    function removeScene(chapterId, sceneId) {
        if (!sceneRows.some(row => row.id === sceneId && row.chapter_id === chapterId)) return false
        try {
            WritingAPI.deleteScene(sceneId)
            sceneRows = sceneRows.filter(row => row.id !== sceneId)
            beatRows = beatRows.filter(row => row.scene_id !== sceneId)
            interactionRows = interactionRows.filter(row => row.scene_id !== sceneId)
            writingSaveError = ""
            revision++
            return true
        } catch (error) {
            writingSaveError = writingError(error, qsTr("移除场景失败"))
            return false
        }
    }

    function requestMoveBeat(chapterId, sceneId, beatId, direction) {
        const ids = beatRows.filter(row => row.scene_id === sceneId
                                        && row.chapter_id === chapterId)
                            .sort((a, b) => a.sort_order - b.sort_order)
                            .map(row => row.id)
        const index = ids.indexOf(beatId)
        if (index < 0 || index + direction < 0 || index + direction >= ids.length) return false
        ;[ids[index], ids[index + direction]] = [ids[index + direction], ids[index]]
        try {
            WritingAPI.reorderBeats(sceneId, ids)
            return reloadWriting()
        } catch (error) {
            writingSaveError = writingError(error, qsTr("调整节拍顺序失败"))
            return false
        }
    }

    function setChapterStatus(status) { return updateChapterField("status_code", status) }

    function toggleInteractionRelation(chapterId, sceneId, interactionId, relationId, checked) {
        if (!interactionRows.some(row => row.id === interactionId && row.scene_id === sceneId
                                         && row.chapter_id === chapterId)
                || !app.story.relationRows.some(row => row.id === relationId)) return false
        const ids = interactionRelationRows.filter(row => row.interaction_id === interactionId)
                                              .map(row => row.relation_id)
                                              .filter(id => id !== relationId)
        if (checked) ids.push(relationId)
        try {
            const links = WritingAPI.setInteractionRelations(interactionId, ids)
            interactionRelationRows = interactionRelationRows
                .filter(row => row.interaction_id !== interactionId).concat(links)
            revision++
            return true
        } catch (error) {
            writingSaveError = writingError(error, qsTr("保存互动关系失败"))
            return false
        }
    }

    function toggleSceneCast(chapterId, sceneId, personaId, checked) {
        if (!sceneRows.some(row => row.id === sceneId && row.chapter_id === chapterId)
                || !app.story.personaRows.some(row => row.id === personaId)) return false
        const ids = sceneCastRows.filter(row => row.scene_id === sceneId)
                                 .map(row => row.persona_id).filter(id => id !== personaId)
        if (checked) ids.push(personaId)
        try {
            const links = WritingAPI.setSceneCast(sceneId, ids)
            sceneCastRows = sceneCastRows.filter(row => row.scene_id !== sceneId).concat(links)
            revision++
            return true
        } catch (error) {
            writingSaveError = writingError(error, qsTr("保存场景人物失败"))
            return false
        }
    }

    function updateBeat(chapterId, sceneId, id, text) {
        if (!beatRows.some(row => row.id === id && row.scene_id === sceneId
                               && row.chapter_id === chapterId)) return false
        try {
            const updated = EntityAPI.update(beatEntityKey, id, { text: text },
                                             { project_id: app.currentProjectId })
            beatRows = beatRows.map(row => row.id === id ? updated : row)
            writingSaveError = ""
            revision++
            return true
        } catch (error) {
            writingSaveError = writingError(error, qsTr("保存节拍失败"))
            return false
        }
    }

    function updateChapterBody(text) {
        if (text === chapterBody) return true
        return updateChapterField("body", text)
    }

    function updateChapterField(field, value) {
        if (!app.selectedChapterId) return false
        const columns = { title: "title", summary: "summary", body: "body",
                          beats: "beats_text", emotion: "emotion",
                          dialogue: "dialogue", focus: "focus", status_code: "status_code" }
        const column = columns[field]
        if (!column || (column === "title" && !String(value).trim())) return false
        try {
            const updated = EntityAPI.update(chapterEntityKey, app.selectedChapterId,
                                             { [column]: value },
                                             { project_id: app.currentProjectId })
            chapterRows = chapterRows.map(row => row.id === updated.id ? updated : row)
            writingSaveError = ""
            revision++
            return true
        } catch (error) {
            writingSaveError = writingError(error, qsTr("保存章节失败"))
            return false
        }
    }

    function updateInteraction(chapterId, sceneId, id, summary) {
        if (!interactionRows.some(row => row.id === id && row.scene_id === sceneId
                                      && row.chapter_id === chapterId)) return false
        try {
            const updated = EntityAPI.update(interactionEntityKey, id,
                                             { summary: summary },
                                             { project_id: app.currentProjectId })
            interactionRows = interactionRows.map(row => row.id === id ? updated : row)
            writingSaveError = ""
            revision++
            return true
        } catch (error) {
            writingSaveError = writingError(error, qsTr("保存互动失败"))
            return false
        }
    }

    function updateSceneField(chapterId, sceneId, field, value) {
        if (!sceneRows.some(row => row.id === sceneId && row.chapter_id === chapterId)) return false
        if (!["title", "summary", "goal", "conflict", "outcome", "author_notes",
              "emotion", "dialogue", "focus"].includes(field)
                || (field === "title" && !String(value).trim())) return false
        try {
            const updated = EntityAPI.update(sceneEntityKey, sceneId,
                                             { [field]: value },
                                             { project_id: app.currentProjectId })
            sceneRows = sceneRows.map(row => row.id === sceneId ? updated : row)
            writingSaveError = ""
            revision++
            return true
        } catch (error) {
            writingSaveError = writingError(error, qsTr("保存场景失败"))
            return false
        }
    }

    function updateVolumeField(id, field, value) {
        const column = { title: "title", body: "outline_text" }[field]
        if (!volumeRows.some(row => row.id === id) || !column
                || (column === "title" && !String(value).trim())) return false
        try {
            const updated = EntityAPI.update(volumeEntityKey, id, { [column]: value },
                                             { project_id: app.currentProjectId })
            volumeRows = volumeRows.map(row => row.id === id ? updated : row)
            writingSaveError = ""
            revision++
            return true
        } catch (error) {
            writingSaveError = writingError(error, qsTr("保存卷失败"))
            return false
        }
    }

    function createVolume(values) {
        const title = (values.title || "").trim()
        if (!title) return { ok: false, message: qsTr("卷名不能为空") }
        if (!app.currentProjectId)
            return { ok: false, message: qsTr("请先选择项目") }
        try {
            const created = ProjectAPI.createVolume(app.currentProjectId, title)
            volumeRows = volumeRows.concat([created])
            writingSaveError = ""
            revision++
            return { ok: true, id: created.id, message: "" }
        } catch (error) {
            writingSaveError = writingError(error, qsTr("新建卷失败"), false)
            return { ok: false, message: writingSaveError }
        }
    }

    function createChapter(values, volumeId) {
        const title = (values.title || "").trim()
        if (!title) return { ok: false, message: qsTr("章节标题不能为空") }
        if (!volumeRows.some(row => row.id === volumeId))
            return { ok: false, message: qsTr("请先选择所属卷") }
        try {
            const created = WritingAPI.createChapter(volumeId, title)
            if (!created?.id)
                throw ApiUtils.apiError(500, "Invalid chapter creation response")
            chapterRows = chapterRows.concat([created])
            app.selectedChapterId = created.id
            writingSaveError = ""
            revision++
            return { ok: true, id: created.id, message: "" }
        } catch (error) {
            writingSaveError = writingError(error, qsTr("新建章节失败"), false)
            return { ok: false, message: writingSaveError }
        }
    }

    function removeVolume(id) {
        if (!volumeRows.some(row => row.id === id))
            return { ok: false, message: qsTr("卷已不存在，请刷新后重试") }
        if (chapterRows.some(row => row.volume_id === id)) {
            writingSaveError = qsTr("请先移动本卷章节，再移除卷")
            return { ok: false, message: writingSaveError }
        }
        try {
            ProjectAPI.deleteVolume(id)
            volumeRows = volumeRows.filter(row => row.id !== id)
            writingSaveError = ""
            revision++
            app.volumeRemoved(id, volumeRows[0]?.id || "")
            return { ok: true, message: "" }
        } catch (error) {
            writingSaveError = writingError(error, qsTr("移除卷失败"), false)
            return { ok: false, message: writingSaveError }
        }
    }

    function setChapterCast(chapterId, personaIds) {
        if (!chapterRows.some(row => row.id === chapterId)) return false
        try {
            const links = WritingAPI.setChapterCast(chapterId, personaIds)
            chapterCastRows = chapterCastRows.filter(row => row.chapter_id !== chapterId)
                                            .concat(links)
            writingSaveError = ""
            revision++
            return true
        } catch (error) {
            writingSaveError = writingError(error, qsTr("保存登场人物失败"))
            return false
        }
    }
}
