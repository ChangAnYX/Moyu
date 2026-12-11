import QtQuick
import QtQuick.Templates as T

T.Popup {
    id: control

    property color modalScrimColor: "#99080b10"
    property color modelessScrimColor: "#20000000"

    property color backgroundColor: Theme.neutralSurface
    property color borderColor: Theme.neutralBorder
    property real panelRadius: Theme.panelRadius

    padding: 16
    closePolicy: T.Popup.CloseOnEscape | T.Popup.CloseOnPressOutside
    background: Rectangle {
        color: control.backgroundColor
        border.color: control.borderColor
        radius: control.panelRadius
    }
    T.Overlay.modal: Rectangle { color: control.modalScrimColor }
    T.Overlay.modeless: Rectangle { color: control.modelessScrimColor }
}
