import QtQuick
import QtQuick.Templates as T

T.ScrollView {
    id: control
    clip: true
    rightPadding: Appearance.scrollbarWidth + Appearance.microSpacing
    T.ScrollBar.vertical: QScrollBar {
        parent: control
        x: control.width - width
        y: control.topPadding
        height: control.availableHeight
        policy: T.ScrollBar.AsNeeded
    }
    T.ScrollBar.horizontal: QScrollBar {
        policy: T.ScrollBar.AlwaysOff
    }
}
