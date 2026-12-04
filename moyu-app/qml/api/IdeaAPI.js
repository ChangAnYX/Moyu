.pragma library
.import MoyuApp 1.0 as Backend
.import "Utils.js" as Utils

// idea
function list(projectId = "", includeArchived = false) {
    return Utils.unwrap(Backend.IdeaController.ideas(projectId, includeArchived))
}

function list(projectId = "", includeArchived = false) {
    return Utils.unwrap(Backend.IdeaController.ideas(projectId, includeArchived))
}

function get(id) {
    return Utils.unwrap(Backend.IdeaController.idea(id))
}

function create(payload) {
    return Utils.unwrap(Backend.IdeaController.createIdea(payload))
}

function update(payload) {
    return Utils.unwrap(Backend.IdeaController.updateIdea(payload))
}

function remove(id) {
    return Utils.unwrap(Backend.IdeaController.deleteIdea(id))
}