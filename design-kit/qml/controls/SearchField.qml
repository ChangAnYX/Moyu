pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Templates as T

T.TextField {
    id: root
    property bool clearable: true
    property bool searchSuggestionsEnabled: false
    property var searchSuggestions: []
    property color contentColor: Theme.neutralText
    property color contentMutedColor: Theme.neutralTextMuted
    property color contentDisabledColor: Theme.neutralTextDisabled
    property color backgroundDisabledColor: Theme.neutralDisabled
    property color backgroundHoverColor: Theme.neutralHover
    property color backgroundColor: Theme.neutralSurface
    property color borderColor: Theme.neutralBorder
    property color accentColor: Theme.accentSurface
    property real controlRadius: Theme.controlRadius
    property real panelRadius: Theme.panelRadius
    readonly property var filteredSearchSuggestions: {
        const query = text.trim().toLowerCase()
        return Array.isArray(searchSuggestions)
               ? searchSuggestions.filter(suggestion => typeof suggestion === "string"
                                                  && suggestion.toLowerCase().includes(query))
               : []
    }
    property bool _suggestionsDismissed: false
    property int _highlightedSuggestionIndex: -1
    readonly property bool _suggestionsAvailable: searchSuggestionsEnabled && enabled && activeFocus
                                                  && !_suggestionsDismissed && filteredSearchSuggestions.length > 0
    signal searchSuggestionSelected(string suggestion)

    function acceptSuggestion(suggestion) {
        _suggestionsDismissed = true
        text = suggestion
        searchSuggestionSelected(suggestion)
        forceActiveFocus()
    }

    onFilteredSearchSuggestionsChanged: _highlightedSuggestionIndex = filteredSearchSuggestions.length > 0 ? 0 : -1
    on_SuggestionsAvailableChanged: {
        if (_suggestionsAvailable)
            suggestionsPopup.open()
        else
            suggestionsPopup.close()
    }

    leftPadding: 30
    rightPadding: clearable && text.length ? 28 : 10
    verticalAlignment: TextInput.AlignVCenter
    color: enabled ? contentColor : contentDisabledColor
    placeholderTextColor: contentMutedColor
    Keys.priority: Keys.BeforeItem
    Keys.onPressed: event => {
        if (!suggestionsPopup.visible)
            return
        if (event.key === Qt.Key_Down) {
            _highlightedSuggestionIndex = Math.min(_highlightedSuggestionIndex + 1, filteredSearchSuggestions.length - 1)
        } else if (event.key === Qt.Key_Up) {
            _highlightedSuggestionIndex = Math.max(_highlightedSuggestionIndex - 1, 0)
        } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            if (_highlightedSuggestionIndex >= 0)
                acceptSuggestion(filteredSearchSuggestions[_highlightedSuggestionIndex])
        } else if (event.key === Qt.Key_Escape) {
            _suggestionsDismissed = true
        } else {
            return
        }
        event.accepted = true
    }

    Connections {
        target: root
        function onTextEdited() { root._suggestionsDismissed = false }
        function onActiveFocusChanged() {
            if (!root.activeFocus)
                root._suggestionsDismissed = false
        }
    }

    background: Rectangle {
        radius: root.controlRadius
        color: !root.enabled ? root.backgroundDisabledColor
               : root.activeFocus ? root.backgroundColor
               : root.hovered ? root.backgroundHoverColor : root.backgroundColor
        border.width: root.activeFocus ? 1.5 : 1
        border.color: root.activeFocus ? root.accentColor : root.borderColor
        Text {
            anchors.fill: parent
            anchors.leftMargin: root.leftPadding
            anchors.rightMargin: root.rightPadding
            text: root.placeholderText
            color: root.placeholderTextColor
            font: root.font
            verticalAlignment: Text.AlignVCenter
            elide: Text.ElideRight
            visible: root.length === 0 && root.preeditText.length === 0
        }
    }
    Icon {
        anchors.left: parent.left
        anchors.leftMargin: 10
        anchors.verticalCenter: parent.verticalCenter
        name: "search"
        color: root.activeFocus ? root.accentColor : root.contentMutedColor
        size: 17
    }

    MouseArea {
        id: arrowArea
        parent: root
        anchors.right: parent.right
        anchors.rightMargin: 9
        anchors.verticalCenter: parent.verticalCenter
        width: 16
        height: 16
        z: 1
        enabled: root.clearable && root.text.length > 0
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clear()

        Icon {
            anchors.fill: parent
            visible: root.clearable && root.text.length > 0
            name: "cancel"
            color: root.contentMutedColor
            size: parent.width
        }

    }

    T.Popup {
        id: suggestionsPopup
        popupType: T.Popup.Item
        y: root.height + 2
        width: root.width
        height: Math.min(suggestionList.implicitHeight + topPadding + bottomPadding, 260)
        padding: 4
        focus: false
        closePolicy: T.Popup.CloseOnEscape | T.Popup.CloseOnPressOutside
        enter: Transition {
            ParallelAnimation {
                NumberAnimation { property: "opacity"; from: 0.5; to: 1; duration: Theme.motionNormal; easing.type: Easing.OutCubic }
                NumberAnimation { target: suggestionBackgroundScale; property: "yScale"; from: 0.7; to: 1; duration: Theme.motionNormal; easing.type: Easing.OutCubic }
                NumberAnimation { target: suggestionContentScale; property: "yScale"; from: 0.7; to: 1; duration: Theme.motionNormal; easing.type: Easing.OutCubic }
            }
        }
        exit: Transition {
            ParallelAnimation {
                NumberAnimation { property: "opacity"; from: 1; to: 0.5; duration: Theme.motionNormal; easing.type: Easing.InCubic }
                NumberAnimation { target: suggestionBackgroundScale; property: "yScale"; from: 1; to: 0.7; duration: Theme.motionNormal; easing.type: Easing.InCubic }
                NumberAnimation { target: suggestionContentScale; property: "yScale"; from: 1; to: 0.7; duration: Theme.motionNormal; easing.type: Easing.InCubic }
            }
        }
        contentItem: ListView {
            id: suggestionList
            clip: true
            implicitHeight: contentHeight
            model: root.filteredSearchSuggestions
            currentIndex: root._highlightedSuggestionIndex
            highlightMoveDuration: 0
            transform: Scale { id: suggestionContentScale; origin.y: 0 }
            delegate: T.ItemDelegate {
                id: suggestionDelegate
                required property int index
                required property string modelData
                width: ListView.view.width
                implicitHeight: 33
                leftPadding: 10
                rightPadding: 10
                hoverEnabled: true
                highlighted: root._highlightedSuggestionIndex === index
                onHoveredChanged: {
                    if (hovered)
                        root._highlightedSuggestionIndex = index
                }
                onClicked: root.acceptSuggestion(modelData)
                contentItem: Text {
                    text: suggestionDelegate.modelData
                    color: root.contentColor
                    font: root.font
                    verticalAlignment: Text.AlignVCenter
                    elide: Text.ElideRight
                }
                background: Rectangle {
                    color: suggestionDelegate.highlighted || suggestionDelegate.hovered
                           ? root.backgroundHoverColor : "transparent"
                    radius: root.controlRadius
                }
            }
        }
        background: Rectangle {
            id: suggestionBackground
            color: root.backgroundColor
            border.color: root.borderColor
            radius: root.panelRadius
            transform: Scale { id: suggestionBackgroundScale; origin.y: 0 }
        }
    }
}
