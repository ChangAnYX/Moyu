import QtQuick
import QtQuick.Templates as T

T.Popup {
    id: control
    padding: Theme.panelPadding
    closePolicy: T.Popup.CloseOnEscape | T.Popup.CloseOnPressOutside
    background: Rectangle {
        color: Theme.panelRaised
        border.color: Theme.borderStrong
        radius: Theme.popupRadius
    }
    T.Overlay.modal: Rectangle { color: Theme.scrim }
    T.Overlay.modeless: Rectangle { color: Theme.scrimModeless }
}
