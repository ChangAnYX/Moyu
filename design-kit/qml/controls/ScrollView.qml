import QtQuick
import QtQuick.Templates as T

T.ScrollView {
    id: control
    clip: true
    rightPadding: Theme.scrollbarWidth + Theme.microSpacing
    T.ScrollBar.vertical: ScrollBar {
        parent: control
        x: control.width - width
        y: control.topPadding
        height: control.availableHeight
        policy: T.ScrollBar.AsNeeded
    }
    T.ScrollBar.horizontal: ScrollBar {
        policy: T.ScrollBar.AlwaysOff
    }
}
