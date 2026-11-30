import QtQuick

Rectangle {
    property bool vertical: true
    property color tone: Theme.borderStrong
    implicitWidth: vertical ? 2 : 40
    implicitHeight: vertical ? 40 : 2
    color: tone
}
