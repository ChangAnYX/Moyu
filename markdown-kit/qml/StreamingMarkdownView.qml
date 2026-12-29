import QtQuick
import QtQuick.Controls
import MarkdownKit

// 流式 Markdown 只读预览
Flickable {
    id: root
    property alias stream: streamModel
    property var rules: []
    contentWidth: width
    contentHeight: textItem.implicitHeight + 48
    clip: true
    MarkdownStream { id: streamModel }
    Text {
        id: textItem
        x: 24; y: 22
        width: Math.max(0, root.width - 48)
        text: streamModel.markdown + (streamModel.running ? "▍" : "")
        textFormat: Text.MarkdownText
        wrapMode: Text.Wrap
        color: "#243632"
        font.family: "Noto Serif CJK SC, Songti SC, SimSun, serif"
        font.pixelSize: 17
        lineHeight: 1.6
    }
}
