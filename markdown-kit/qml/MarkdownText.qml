import QtQuick

Text {
    property string markdown: ""
    text: markdown
    textFormat: Text.MarkdownText
    wrapMode: Text.Wrap
}
