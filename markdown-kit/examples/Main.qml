import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import MarkdownKit as MK

ApplicationWindow {
    id: window
    width: 1120
    height: 820
    minimumWidth: 580
    minimumHeight: 520
    visible: true
    title: "江湖夜雨 · MarkdownKit Playground"
    color: palette.paper

    QtObject {
        id: palette
        property color paper: "#FCFDFB"
        property color ink: "#243632"
        property color pine: "#225C50"
        property color vermilion: "#A44731"
        property color line: "#D9E3DE"
        property color wash: "#F1F6F3"
        property color muted: "#71817A"
        property color selected: "#CBE7DE"
    }

    property string initialText: "%% 客栈\n夜雨敲着青瓦，客栈里只剩一盏灯。\n%> 木门被风推开，来人带着一身湿冷。\n店家把热茶放在桌边，没有问他的姓名。\n\n%% 后院\n更深时，檐下的水声忽然停了。\n墙头掠过一道影子，落进积水里。\n沈砚握住刀柄，听见廊下有人轻轻叹气。\n\n%% 竹林\n天将亮未亮，山路被薄雾封住。\n竹叶上积着昨夜的雨，风过时，像远处有人翻书。\n他把那封未拆的信收进怀里，独自向北。"
    property var sceneNames: ["客栈", "后院", "竹林"]
    property int activeScene: 0
    property bool darkAppearance: false
    property string activePanel: "批注"
    property string streamToken: ""
    property string revisionToken: ""
    property int streamStep: 0
    property var palette: ({
        paper: darkAppearance ? "#F0F4EF" : "#FCFDFB",
        ink: "#243632",
        pine: darkAppearance ? "#315D4A" : "#225C50",
        vermilion: "#A44731",
        line: darkAppearance ? "#CBD7CA" : "#D9E3DE",
        wash: darkAppearance ? "#E5ECE4" : "#F1F6F3",
        muted: "#71817A",
        selected: darkAppearance ? "#D3E2D1" : "#CBE7DE"
    })


    ColumnLayout {
        anchors.fill: parent
        spacing: 0

        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 58
            color: palette.paper
            Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: palette.line }
            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 22
                anchors.rightMargin: 20
                spacing: 14
                Label {
                    text: "墨"
                    color: palette.paper
                    font.pixelSize: 17
                    font.bold: true
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    Layout.preferredWidth: 32
                    Layout.preferredHeight: 32
                    background: Rectangle { color: palette.pine; radius: 16 }
                }
                ColumnLayout {
                    spacing: 0
                    Label { text: "MarkdownKit"; color: palette.ink; font.pixelSize: 14; font.weight: Font.DemiBold }
                    Label { text: "原生写作与审阅"; color: palette.muted; font.pixelSize: 11 }
                }
                Item { Layout.fillWidth: true }
                Button { text: "写作"; highlighted: editor.mode === "live"; onClicked: editor.mode = "live" }
                Button { text: "阅读"; highlighted: editor.mode === "read"; onClicked: editor.mode = "read" }
                Button { text: "源码"; highlighted: editor.mode === "source"; onClicked: editor.mode = "source" }
                ToolButton {
                    text: window.darkAppearance ? "☼" : "◐"
                    ToolTip.visible: hovered
                    ToolTip.text: "切换外观"
                    onClicked: window.darkAppearance = !window.darkAppearance
                }
            }
        }

        Flickable {
            id: toolbarScroll
            Layout.fillWidth: true
            Layout.preferredHeight: 52
            contentWidth: toolbar.implicitWidth + 48
            contentHeight: height
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            RowLayout {
                id: toolbar
                anchors.left: parent.left
                anchors.leftMargin: 24
                anchors.verticalCenter: parent.verticalCenter
                spacing: 6
                Button { text: "B"; font.bold: true; onClicked: editor.toggleBold() }
                Button { text: "斜"; font.italic: true; onClicked: editor.toggleItalic() }
                Button { text: "选取一段"; onClicked: editor.selectRange(0, Math.min(18, editor.document.markdown.length)) }
                Button { text: "查找雨"; onClicked: editor.findNext("雨") }
                Button { text: "批注"; onClicked: editor.requestAnnotation() }
                Button { text: "撤销"; enabled: editor.canUndo; onClicked: editor.undo() }
                Button { text: "重做"; enabled: editor.canRedo; onClicked: editor.redo() }
                Item { Layout.fillWidth: true; Layout.minimumWidth: 6 }
                Label { text: "区段"; color: palette.muted; font.pixelSize: 11 }
                ComboBox {
                    id: stylePicker
                    model: ["heading", "divider", "minimal", "hidden", "source"]
                    currentIndex: 0
                    onActivated: editor.sectionStyle = currentText
                    implicitWidth: 120
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.leftMargin: 22
            Layout.rightMargin: 22
            Layout.bottomMargin: 10
            spacing: 20

            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.maximumWidth: 790
                Layout.alignment: Qt.AlignHCenter
                spacing: 0
                RowLayout {
                    Layout.fillWidth: true
                    Layout.bottomMargin: 12
                    Label { text: "第七章"; color: palette.muted; font.pixelSize: 12 }
                    Label { text: "／"; color: palette.line; font.pixelSize: 12 }
                    Label { text: "江湖夜雨"; color: palette.ink; font.pixelSize: 13; font.weight: Font.Medium }
                    Item { Layout.fillWidth: true }
                    Label { text: "三处场景"; color: palette.muted; font.pixelSize: 11 }
                }
                RowLayout {
                    Layout.fillWidth: true
                    Layout.bottomMargin: 10
                    spacing: 8
                    Repeater {
                        model: window.sceneNames
                        delegate: Button {
                            required property int index
                            required property string modelData
                            text: modelData
                            highlighted: window.activeScene === index
                            onClicked: {
                                window.activeScene = index
                                editor.scrollToPosition(editor.document.markdown.indexOf("%% " + modelData))
                            }
                        }
                    }
                    Item { Layout.fillWidth: true }
                }

                Rectangle {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    color: palette.paper
                    border.color: palette.line
                    border.width: 1
                    radius: 5
                    clip: true
                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 20
                        spacing: 8
                        Label {
                            text: "江湖夜雨"
                            color: palette.ink
                            font.family: "Noto Serif CJK SC, Songti SC, SimSun, serif"
                            font.pixelSize: 30
                            font.weight: Font.Medium
                        }
                        Label {
                            text: "雨夜投宿，旧信未拆。"
                            color: palette.muted
                            font.family: "Noto Serif CJK SC, Songti SC, SimSun, serif"
                            font.pixelSize: 13
                        }
                        Rectangle { Layout.fillWidth: true; height: 1; color: palette.line }
                        MK.MarkdownEditor {
                            id: editor
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            mode: "live"
                            sectionStyle: "heading"
                            annotationMode: "default"
                            author: "沈砚"
                            revisionVisible: true
                            document.rules: [
                                { name: "scene", marker: "%%", level: 1 },
                                { name: "beat", marker: "%>", level: 2 },
                                { name: "highlight", kind: "inline", marker: "==", closing: "==" }
                            ]
                            Component.onCompleted: document.resetContent("jianghu-night-rain", window.initialText)
                        }
                    }
                }
                RowLayout {
                    Layout.fillWidth: true
                    Layout.topMargin: 7
                    Label { text: editor.mode === "source" ? "源码 · UTF-16 选区" : editor.mode === "read" ? "阅读 · 当前章节" : "正文 · 可直接编辑"; color: palette.muted; font.pixelSize: 11 }
                    Item { Layout.fillWidth: true }
                    Label { text: editor.canUndo ? "有未撤销的编辑" : "当前章节"; color: palette.muted; font.pixelSize: 11 }
                }
            }

            ColumnLayout {
                id: reviewTray
                Layout.preferredWidth: Math.min(280, Math.max(210, window.width * 0.25))
                Layout.fillHeight: true
                visible: window.width >= 850
                spacing: 10
                Label { text: "审阅"; color: palette.ink; font.pixelSize: 15; font.weight: Font.DemiBold }
                RowLayout {
                    Layout.fillWidth: true
                    Button { text: "批注"; highlighted: window.activePanel === "批注"; onClicked: window.activePanel = "批注" }
                    Button { text: "修订"; highlighted: window.activePanel === "修订"; onClicked: window.activePanel = "修订" }
                }
                ScrollView {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    ColumnLayout {
                        width: reviewTray.width
                        spacing: 10
                        visible: window.activePanel === "批注"
                        Label { text: "沿着正文留下的对话"; color: palette.muted; font.pixelSize: 11; wrapMode: Text.Wrap }
                        Button {
                            text: "为木门一段添加批注"
                            Layout.fillWidth: true
                            onClicked: {
                                var pos = editor.document.markdown.indexOf("木门被风推开")
                                var id = editor.annotations.add(pos, pos + 15, "这一处让人物进场更有重量。", "林笙")
                                editor.annotations.reply(id, "保留‘湿冷’，它和后面的雨声相照应。", "沈砚")
                                editor.annotations.reply(id, "已按这个方向改过一遍。", "林笙")
                                editor.annotations.setMode(id, "timeline")
                                editor.openThread(id)
                            }
                        }
                        Repeater {
                            model: editor.annotations.threads
                            delegate: Rectangle {
                                required property var modelData
                                Layout.fillWidth: true
                                implicitHeight: threadContent.implicitHeight + 22
                                color: palette.wash
                                radius: 5
                                border.color: palette.line
                                ColumnLayout {
                                    id: threadContent
                                    anchors.fill: parent
                                    anchors.margins: 11
                                    spacing: 7
                                    Label { text: modelData.entries && modelData.entries.length ? modelData.entries[0].author : "批注"; color: palette.pine; font.pixelSize: 11; font.weight: Font.DemiBold }
                                    Label { text: modelData.quote || "选中正文处的讨论"; color: palette.muted; font.pixelSize: 11; wrapMode: Text.Wrap; Layout.fillWidth: true }
                                    Label { text: modelData.entries && modelData.entries.length ? modelData.entries[modelData.entries.length - 1].content : ""; color: palette.ink; font.pixelSize: 13; wrapMode: Text.Wrap; Layout.fillWidth: true }
                                    Button { text: "展开时间线"; onClicked: { editor.annotations.setMode(modelData.id, "timeline"); editor.openThread(modelData.id) } }
                                }
                            }
                        }
                        Label {
                            Layout.fillWidth: true
                            visible: editor.annotations.threads.length === 0
                            text: "选中一段文字后添加批注；回复会按时间进入同一条讨论。"
                            color: palette.muted
                            font.pixelSize: 12
                            wrapMode: Text.Wrap
                        }
                    }
                    ColumnLayout {
                        width: reviewTray.width
                        spacing: 10
                        visible: window.activePanel === "修订"
                        Label { text: "生成建议，确认后再写入正文"; color: palette.muted; font.pixelSize: 11; wrapMode: Text.Wrap }
                        Button {
                            text: editor.revision.running ? "停止生成" : "生成一段修订"
                            Layout.fillWidth: true
                            onClicked: {
                                if (editor.revision.running) {
                                    editor.revision.cancel(window.revisionToken)
                                } else {
                                    var source = "他把那封未拆的信收进怀里，独自向北。"
                                    var start = editor.document.markdown.indexOf(source)
                                    editor.proposalPosition = start
                                    window.revisionToken = editor.revision.begin(start, start + source.length)
                                    editor.revision.append(window.revisionToken, "他把那封未拆的信收进怀里，")
                                    editor.revision.append(window.revisionToken, "独自向北。山风穿过竹林，")
                                    editor.revision.append(window.revisionToken, "吹散了脚边最后一缕薄雾。")
                                    editor.revision.finish(window.revisionToken)
                                }
                            }
                        }
                        Label { text: "修订差异"; color: palette.ink; font.pixelSize: 13; font.weight: Font.Medium }
                        Repeater {
                            model: editor.revision.changes
                            delegate: Rectangle {
                                required property var modelData
                                Layout.fillWidth: true
                                implicitHeight: changeText.implicitHeight + 22
                                color: palette.wash
                                border.color: palette.line
                                radius: 5
                                ColumnLayout {
                                    id: changeText
                                    anchors.fill: parent
                                    anchors.margins: 11
                                    spacing: 7
                                    Label { text: "原文"; color: palette.vermilion; font.pixelSize: 11 }
                                    Label { text: modelData.before || "（空）"; color: palette.ink; wrapMode: Text.Wrap; Layout.fillWidth: true; font.pixelSize: 12 }
                                    Label { text: "建议"; color: palette.pine; font.pixelSize: 11 }
                                    Label { text: modelData.after || "（删除）"; color: palette.ink; wrapMode: Text.Wrap; Layout.fillWidth: true; font.pixelSize: 12 }
                                }
                            }
                        }
                        RowLayout {
                            Layout.fillWidth: true
                            Button { text: "接受全部"; enabled: editor.revision.changes.length > 0 && !editor.revision.stale; onClicked: editor.revision.acceptAll() }
                            Button { text: "拒绝"; enabled: editor.revision.changes.length > 0; onClicked: editor.revision.rejectAll() }
                        }
                        Label {
                            visible: editor.revision.changes.length === 0
                            text: "候选先与正文分开显示；接受后才成为一次正文事务。"
                            color: palette.muted
                            font.pixelSize: 12
                            wrapMode: Text.Wrap
                        }
                        Label { visible: editor.revision.stale; text: "正文已变化，此候选已过期。"; color: palette.vermilion; wrapMode: Text.Wrap }
                    }
                }
            }
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 172
            color: palette.wash
            border.color: palette.line
            ColumnLayout {
                anchors.fill: parent
                anchors.leftMargin: 22
                anchors.rightMargin: 22
                anchors.topMargin: 11
                anchors.bottomMargin: 10
                spacing: 6
                RowLayout {
                    Layout.fillWidth: true
                    Label { text: "流式阅读"; color: palette.ink; font.pixelSize: 14; font.weight: Font.DemiBold }
                    Label { text: "独立候选，不改正文"; color: palette.muted; font.pixelSize: 11 }
                    Item { Layout.fillWidth: true }
                    Button {
                        text: reader.stream.running ? "取消" : "分片演示"
                        onClicked: {
                            if (reader.stream.running) reader.stream.cancel(window.streamToken)
                            else {
                                window.streamStep = 0
                                window.streamToken = reader.stream.begin()
                                streamTimer.start()
                            }
                        }
                    }
                }
                MK.StreamingMarkdownView {
                    id: reader
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    rules: [
                        { name: "scene", marker: "%%", level: 1 },
                        { name: "beat", marker: "%>", level: 2 },
                        { name: "highlight", kind: "inline", marker: "==", closing: "==" }
                    ]
                }
                Label { text: "片段按顺序进入预览；完成或取消后都不会写入上方章节。"; color: palette.muted; font.pixelSize: 10 }
            }
        }
    }

    Timer {
        id: streamTimer
        interval: 520
        repeat: true
        onTriggered: {
            var chunks = ["%% 行舟\n", "雨停时，", "渡口的灯还亮着。\n", "%> 他把斗笠放在船头，", "听见江面传来一声短笛。"]
            if (window.streamStep < chunks.length) {
                reader.stream.append(window.streamToken, chunks[window.streamStep])
                window.streamStep += 1
            } else {
                reader.stream.finish(window.streamToken)
                stop()
            }
        }
    }
}
