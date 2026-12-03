import QtQuick
import QtQuick.Templates as T

T.Popup {
    id: control
    property color modalScrimColor: "#99080b10"
    property color modelessScrimColor: "#20000000"
    padding: 16
    closePolicy: T.Popup.CloseOnEscape | T.Popup.CloseOnPressOutside
    background: Rectangle {
        color: Theme.neutralSurface
        border.color: Theme.neutralBorder
        radius: Theme.panelRadius
    }
    T.Overlay.modal: Rectangle { color: control.modalScrimColor }
    T.Overlay.modeless: Rectangle { color: control.modelessScrimColor }
}
