import QtQuick
import QtQuick.Templates as T

T.ScrollView {
    id: control
    clip: true
    rightPadding: 0
    // The chosen ancestor supplies only the right edge; the track keeps this view's vertical bounds.
    property Item scrollBarEdgeItem: control

    function scrollBarTop() {
        let offset = control.topPadding;
        let item = control;
        while (item && item !== control.scrollBarEdgeItem) {
            offset += item.y;
            item = item.parent;
        }
        return offset;
    }

    T.ScrollBar.vertical: ScrollBar {
        objectName: control.objectName.length > 0
                    ? control.objectName + "VerticalScrollBar" : "designKitVerticalScrollBar"
        parent: control.scrollBarEdgeItem
        x: parent.width - width - (parent === control ? 0 : 1)
        y: control.scrollBarTop()
        height: control.availableHeight
        z: 10
        policy: T.ScrollBar.AsNeeded
        visible: control.visible && policy !== T.ScrollBar.AlwaysOff && size < 1
    }
    T.ScrollBar.horizontal: ScrollBar {
        policy: T.ScrollBar.AlwaysOff
    }
}
