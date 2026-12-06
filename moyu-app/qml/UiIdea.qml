pragma Singleton

import QtQuick

QtObject {
    signal changed()
    function ideas() { return ({ code: 200, data: [], message: "" }) }
    function idea() { return ({ code: 404, data: null, message: "" }) }
    function tags() { return ({ code: 200, data: [], message: "" }) }
    function createIdea() { return ({ code: 400, data: null, message: "" }) }
    function createIdeaWithTags() { return ({ code: 400, data: null, message: "" }) }
    function updateIdea() { return ({ code: 400, data: null, message: "" }) }
    function updateIdeaWithTags() { return ({ code: 400, data: null, message: "" }) }
    function deleteIdea() { return ({ code: 400, data: null, message: "" }) }
}
