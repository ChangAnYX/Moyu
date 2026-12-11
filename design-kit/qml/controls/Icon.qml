import QtQuick

Text {
    id: root

    property string name: ""
    property int codepoint: -1
    property int size: 16
    property color contentColor: Theme.neutralText
    property color contentDisabledColor: Theme.neutralTextDisabled

    text: codepoint >= 0 ? String.fromCodePoint(codepoint) : Icons.glyph(name)
    visible: Icons.status === FontLoader.Ready && text.length > 0
    color: enabled ? root.contentColor : root.contentDisabledColor
    font.family: Icons.name
    font.pixelSize: size
    horizontalAlignment: Text.AlignHCenter
    verticalAlignment: Text.AlignVCenter
}
