import QtQuick
import QtQuick.Templates as T

T.Popup {
    id: control
    padding: Appearance.panelPadding
    closePolicy: T.Popup.CloseOnEscape | T.Popup.CloseOnPressOutside
    background: Rectangle {
        color: Appearance.panelRaised
        border.color: Appearance.borderStrong
        radius: Appearance.popupRadius
    }
    T.Overlay.modal: Rectangle { color: Appearance.scrim }
    T.Overlay.modeless: Rectangle { color: "#20000000" }
}
