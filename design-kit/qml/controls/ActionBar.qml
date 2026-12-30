pragma ComponentBehavior: Bound
import QtQuick
import QtQml.Models

Item {
    id: root
    property var actions: []
    property var hiddenActionIds: []
    property bool reveal: true
    property bool customizationEnabled: true
    signal triggered(string actionId)
    signal hiddenActionsChanged(var actionIds)
    implicitHeight: 28
    implicitWidth: Math.min(5, eligible.length) * 28 + 28
    readonly property var eligible: actions.filter(a => a.visible !== false && hiddenActionIds.indexOf(a.id) < 0)
    readonly property int capacity: Math.max(0, Math.floor((width - 28) / 28))
    readonly property var directActions: eligible.filter(a => !a.overflowOnly)
        .slice().sort((a, b) => (b.priority || 0) - (a.priority || 0)).slice(0, capacity)
    readonly property var overflowActions: eligible.filter(a => directActions.findIndex(d => d.id === a.id) < 0)
    function toggleHidden(id: string): void {
        let next = hiddenActionIds.slice()
        const i = next.indexOf(id)
        if (i < 0) next.push(id); else next.splice(i, 1)
        hiddenActionIds = next
        hiddenActionsChanged(next)
    }
    Row {
        anchors.right: parent.right
        height: parent.height
        spacing: 0
        Repeater {
            model: root.directActions
            delegate: IconButton {
                required property var modelData
                width: 28; height: 28
                objectName: "action-" + modelData.id
                iconName: modelData.icon || ""
                glyph: modelData.glyph || ""
                hint: (modelData.text || modelData.id) + (modelData.shortcut ? " (" + modelData.shortcut + ")" : "")
                selected: modelData.checked === true
                opacity: root.reveal || modelData.alwaysVisible || activeFocus || overflow.visible ? 1 : 0
                enabled: modelData.enabled !== false && opacity > 0
                onClicked: root.triggered(modelData.id)
                Behavior on opacity { NumberAnimation { duration: Theme.motionFast } }
            }
        }
        IconButton {
            id: more
            objectName: "action-more"
            width: 28; height: 28
            glyph: "···"; hint: qsTr("更多操作")
            onClicked: overflow.popup()
        }
    }
    Menu {
        id: overflow
        parent: more
        y: more.height
        Instantiator {
            model: root.overflowActions
            delegate: MenuItem {
                required property var modelData
                text: modelData.text || modelData.id
                enabled: modelData.enabled !== false
                checkable: modelData.checkable === true
                checked: modelData.checked === true
                onTriggered: root.triggered(modelData.id)
            }
            onObjectAdded: (index, object) => overflow.insertItem(index, object)
            onObjectRemoved: (index, object) => overflow.removeItem(object)
        }
        MenuSeparator { visible: root.customizationEnabled }
        Menu {
            id: customizationMenu
            title: qsTr("自定义工具条")
            enabled: root.customizationEnabled
            Instantiator {
                model: root.actions.filter(a => !a.overflowOnly && a.visible !== false)
                delegate: MenuItem {
                    required property var modelData
                    text: modelData.text || modelData.id
                    checkable: true
                    checked: root.hiddenActionIds.indexOf(modelData.id) < 0
                    onTriggered: root.toggleHidden(modelData.id)
                }
                onObjectAdded: (index, object) => customizationMenu.insertItem(index, object)
                onObjectRemoved: (index, object) => customizationMenu.removeItem(object)
            }
            MenuSeparator {}
            MenuItem {
                text: qsTr("恢复全部操作")
                onTriggered: { root.hiddenActionIds = []; root.hiddenActionsChanged([]) }
            }
        }
    }
}
