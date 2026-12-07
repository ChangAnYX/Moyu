pragma Singleton

import QtQml
import MoyuApp
import "Utils.js" as Utils

QtObject {
    function entities() { return Utils.unwrap(GenericController.entities()) }
    function describe(entity) { return Utils.unwrap(GenericController.describe(entity)) }
    function list(entity, request) { return Utils.unwrap(GenericController.list(entity, request || {})) }

    function listAll(entity, request) {
        const options = Object.assign({}, request || {})
        const rows = []
        const start = options.offset || 0
        options.limit = 200
        while (true) {
            options.offset = start + rows.length
            const page = list(entity, options)
            const sourceRows = page && page.rows
            const total = Number(page && page.total)
            if (!sourceRows || typeof sourceRows.length !== "number"
                    || !Number.isFinite(total) || Math.floor(total) !== total || total < 0)
                throw Utils.apiError(500, "Invalid paginated response")
            const batch = []
            for (let index = 0; index < sourceRows.length; ++index)
                batch.push(sourceRows[index])
            rows.push(...batch)
            if (options.offset + batch.length >= total)
                return { rows: rows, total: total }
            if (batch.length === 0)
                throw Utils.apiError(500, "Incomplete paginated response")
        }
    }

    function get(entity, id, scope) {
        return Utils.unwrap(GenericController.get(entity, id, scope || {}))
    }
    function create(entity, fields, scope) {
        const row = Utils.unwrap(GenericController.create(entity, fields, scope || {}))
        DataChanges.changed(entity, scope || {})
        return row
    }
    function update(entity, id, fields, scope) {
        const row = Utils.unwrap(GenericController.update(entity, id, fields, scope || {}))
        DataChanges.changed(entity, scope || {})
        return row
    }
    function setArchived(entity, id, archived, scope) {
        const row = Utils.unwrap(GenericController.setArchived(entity, id, archived, scope || {}))
        DataChanges.changed(entity, scope || {})
        return row
    }
    function remove(entity, id, scope) {
        const result = Utils.unwrap(GenericController.remove(entity, id, scope || {}))
        DataChanges.changed(entity, scope || {})
        return result
    }
}
