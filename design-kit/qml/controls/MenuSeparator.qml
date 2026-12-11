import QtQuick
import QtQuick.Templates as T

T.MenuSeparator {
    id: control

    property color borderColor: Theme.neutralBorder

    implicitHeight: 11
    leftPadding: 8
    rightPadding: 8
    topPadding: 5
    bottomPadding: 5
    contentItem: Rectangle {
        implicitHeight: 1
        color: control.borderColor
    }
}

