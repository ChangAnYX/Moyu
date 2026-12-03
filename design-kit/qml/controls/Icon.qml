import QtQuick

Text {
    id: root

    property string name: ""
    property int codepoint: -1
    property int size: 16

    text: codepoint >= 0 ? String.fromCodePoint(codepoint) : Icons.glyph(name)
    visible: Icons.status === FontLoader.Ready && text.length > 0
    color: enabled ? Theme.neutralText : Theme.neutralTextDisabled
    font.family: Icons.name
    font.pixelSize: size
    horizontalAlignment: Text.AlignHCenter
    verticalAlignment: Text.AlignVCenter
}
