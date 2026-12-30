import QtQuick
import MarkdownKit

// 只读 Markdown 阅读视图
Flickable {
    id: root
    property string markdown: ""
    property var rules: []
    property color textColor: "#243632"
    contentWidth: width
    contentHeight: body.implicitHeight + 60
    clip: true
    Text {
        id: body
        x: 28; y: 28; width: Math.max(0, root.width - 56)
        text: root.markdown
        textFormat: Text.MarkdownText
        wrapMode: Text.Wrap
        color: root.textColor
        font.family: "Noto Serif CJK SC, Songti SC, SimSun, serif"
        font.pixelSize: 17
        lineHeight: 1.65
    }
}
