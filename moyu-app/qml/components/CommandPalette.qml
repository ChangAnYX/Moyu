import QtQuick
import QtQuick.Templates as T

import DesignKit as DK

DK.Popup {
    modalScrimColor: AppTheme.scrim
    modelessScrimColor: AppTheme.scrimSoft
    id: root
    property var model: []
    property string emptyText: "没有匹配的命令"
    readonly property alias count: results.count
    property alias currentIndex: results.currentIndex
    signal activated(var entry)

    padding: AppTheme.spacingSm
    focus: false
    closePolicy: T.Popup.CloseOnEscape | T.Popup.CloseOnPressOutside

    function moveSelection(delta: int): void {
        results.currentIndex = Math.max(0, Math.min(results.count - 1, results.currentIndex + delta))
    }
    function selectedEntry(): var {
        return results.currentIndex >= 0 ? model[results.currentIndex] : null
    }

    contentItem: Item {
        ListView {
            id: results
            anchors.fill: parent
            clip: true
            currentIndex: 0
            model: root.model
            delegate: Rectangle {
                id: resultRow
                required property var modelData
                required property int index
                width: ListView.view.width
                height: 48
                radius: AppTheme.controlRadius
                color: results.currentIndex === index ? AppTheme.accentContainer : AppTheme.transparent
                Text {
                    anchors.left: parent.left
                    anchors.leftMargin: AppTheme.spacingSm
                    anchors.top: parent.top
                    anchors.topMargin: AppTheme.spacingSm
                    text: resultRow.modelData.title || ""
                    color: AppTheme.textPrimary
                    font.pixelSize: AppTheme.fontSizeBody
                }
                Text {
                    anchors.left: parent.left
                    anchors.leftMargin: AppTheme.spacingSm
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: AppTheme.spacingSm
                    text: resultRow.modelData.detail || ""
                    color: AppTheme.textSecondary
                    font.pixelSize: AppTheme.fontSizeCaption
                }
                HoverHandler { onHoveredChanged: if (hovered) results.currentIndex = resultRow.index }
                TapHandler { onTapped: root.activated(resultRow.modelData) }
            }
        }
        EmptyState {
            anchors.centerIn: parent
            visible: results.count === 0
            text: root.emptyText
        }
    }
}
