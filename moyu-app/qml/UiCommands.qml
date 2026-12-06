pragma Singleton

import QtQuick

QtObject {
    readonly property bool canGoBack: false
    readonly property var results: []
    function executeCommand() { return false }
    function goBack() {}
    function revertFailedNavigation() {}
    function setQuery() {}
}
