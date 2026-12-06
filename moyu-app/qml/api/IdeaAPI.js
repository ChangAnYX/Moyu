.pragma library
.import MoyuApp 1.0 as Backend
.import "Utils.js" as Utils

// idea
function list(projectId = "", includeArchived = false) {
    return Utils.unwrap(Backend.UiIdea.ideas(projectId, includeArchived))
}

function list(projectId = "", includeArchived = false) {
    return Utils.unwrap(Backend.UiIdea.ideas(projectId, includeArchived))
}

function get(id) {
    return Utils.unwrap(Backend.UiIdea.idea(id))
}

function create(payload) {
    return Utils.unwrap(Backend.UiIdea.createIdea(payload))
}

function update(payload) {
    return Utils.unwrap(Backend.UiIdea.updateIdea(payload))
}

function remove(id) {
    return Utils.unwrap(Backend.UiIdea.deleteIdea(id))
}