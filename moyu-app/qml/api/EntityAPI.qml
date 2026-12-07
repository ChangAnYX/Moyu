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
            if (!page || !Array.isArray(page.rows)
                    || !Number.isInteger(page.total) || page.total < 0)
                throw Utils.apiError(500, "Invalid paginated response")
            const batch = page.rows
            rows.push(...batch)
            if (options.offset + batch.length >= page.total)
                return { rows: rows, total: page.total }
            if (batch.length === 0)
                throw Utils.apiError(500, "Incomplete paginated response")
        }
    }

    function get(entity, id, scope) {
        return Utils.unwrap(GenericController.get(entity, id, scope || {}))
    }
    function create(entity, fields, scope) {
        return Utils.unwrap(GenericController.create(entity, fields, scope || {}))
    }
    function update(entity, id, fields, scope) {
        return Utils.unwrap(GenericController.update(entity, id, fields, scope || {}))
    }
    function setArchived(entity, id, archived, scope) {
        return Utils.unwrap(GenericController.setArchived(entity, id, archived, scope || {}))
    }
    function remove(entity, id, scope) {
        return Utils.unwrap(GenericController.remove(entity, id, scope || {}))
    }
}
