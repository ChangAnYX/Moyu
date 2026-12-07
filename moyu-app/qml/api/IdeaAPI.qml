pragma Singleton

import QtQml
import MoyuApp
import "Utils.js" as Utils

QtObject {
    function remove(id) { return Utils.unwrap(IdeaController.deleteIdea(id)) }
}
