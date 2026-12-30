import QtQuick
import QtQuick.Controls
import MarkdownKit

Flickable {
    id: root
    property alias stream: streamModel
    property alias rules: streamModel.rules
    contentWidth: width
    contentHeight: body.implicitHeight + 44
    clip: true
    ScrollBar.vertical: ScrollBar {}
    ListModel { id: stable }
    MarkdownStream {
        id: streamModel
        onRegionsReset: stable.clear()
        onRegionReady: region => stable.append({source: region})
        onStreamFinished: stable.clear()
    }
    component Paragraph: Text {
        width: body.width
        textFormat: Text.MarkdownText
        wrapMode: Text.Wrap
        color: "#243632"
        font.pixelSize: 17
        lineHeight: 1.5
    }
    Column {
        id: body
        x: 24; y: 22
        width: Math.max(0,root.width-48)
        spacing: 8
        Repeater {
            model: stable
            delegate: Paragraph {
                required property string source
                text: source
            }
        }
        Paragraph {
            objectName: "streamTail"
            textFormat: streamModel.running ? Text.PlainText : Text.MarkdownText
            text: streamModel.running ? streamModel.pendingText + "▍" : streamModel.markdown
        }
    }
}
