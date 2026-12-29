import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import MarkdownKit

Item {
    id: root
    property alias document: doc
    property alias annotations: annotationModel
    property alias revision: revisionModel
    // 当前模式：实时编辑、源码或阅读。
    property string mode: "live"
    // 自定义区段标记的显示样式。
    property string sectionStyle: "heading"
    // 批注的默认显示方式。
    property string annotationMode: "default"
    property string author: qsTr("")
    property bool revisionVisible: true
    property int proposalPosition: -1
    property int layoutSerial: 0
    property var annotationDelegate: null
    property var markerDelegate: null
    property string placeholderText: qsTr("")
    readonly property string markdown: doc.markdown
    readonly property bool canUndo: doc.canUndo
    readonly property bool canRedo: doc.canRedo
    readonly property int selectionStart: edit.selectionStart
    readonly property int selectionEnd: edit.selectionEnd
    property color textColor: "#243632"
    property color selectionColor: "#CBE7DE"
    property string fontFamily: "Noto Serif CJK SC, Songti SC, SimSun, serif"
    property int fontPixelSize: 18
    property var _slots: ({})
    property bool _projecting: false
    property string _lastDisplay: ""

    signal edited()
    signal annotationRequested(int start, int end)

    function reserve(key, sourcePos, height) {
        const next = Object.assign({}, _slots)
        if (height <= 0) delete next[key]
        else next[key] = ({ position: sourcePos, height: height })
        _slots = next
        layoutSerial++
    }
    function rectAt(sourcePos) {
        const p = Math.max(0, Math.min(doc.sourceToVisual(sourcePos), edit.text.length))
        const r = edit.positionToRectangle(p)
        return Qt.rect(r.x, r.y + edit.contentY, r.width, r.height)
    }
    function slotY(key) {
        const slot = _slots[key]
        if (!slot) return 0
        const r = rectAt(slot.position)
        let offset = 0
        for (const k in _slots) {
            const s = _slots[k]
            if (s.position < slot.position) offset += s.height
        }
        return r.y + r.height + offset
    }
    function scrollToPosition(pos) {
        const r = rectAt(pos)
        flick.contentY = Math.max(0, r.y - 70)
    }
    function selectRange(start, end) {
        if (mode === "source") edit.select(Math.max(0, start), Math.min(edit.text.length, end))
        else edit.select(doc.sourceToVisual(start), doc.sourceToVisual(end))
        edit.forceActiveFocus()
    }
    function requestAnnotation() {
        const visualStart = edit.selectionStart >= 0 ? edit.selectionStart : edit.cursorPosition
        const visualEnd = edit.selectionEnd >= 0 ? edit.selectionEnd : edit.cursorPosition
        const start = mode === "source" ? visualStart : doc.visualToSource(visualStart)
        const end = mode === "source" ? visualEnd : doc.visualToSource(visualEnd)
        annotationRequested(start, end)
        annotationLayer.request(start, end)
    }
    function openThread(id) { return annotationLayer.openThread(id) }
    function undo() { return doc.undo() }
    function redo() { return doc.redo() }
    function toggleBold() {
        if (edit.selectionStart < 0 || edit.selectionEnd <= edit.selectionStart) return false
        const s = mode === "source" ? edit.selectionStart : doc.visualToSource(edit.selectionStart)
        const e = mode === "source" ? edit.selectionEnd : doc.visualToSource(edit.selectionEnd)
        const value = doc.markdown.slice(s, e)
        doc.replace(s, e, "**" + value + "**")
        selectRange(s + 2, e + 2)
        return true
    }
    function toggleItalic() {
        if (edit.selectionStart < 0 || edit.selectionEnd <= edit.selectionStart) return false
        const s = mode === "source" ? edit.selectionStart : doc.visualToSource(edit.selectionStart)
        const e = mode === "source" ? edit.selectionEnd : doc.visualToSource(edit.selectionEnd)
        const value = doc.markdown.slice(s, e)
        doc.replace(s, e, "*" + value + "*")
        selectRange(s + 1, e + 1)
        return true
    }
    function findNext(query) {
        if (!query) return -1
        const source = mode === "source" ? doc.markdown : _plainTextForDisplay(doc.markdown)
        const cursor = mode === "source" ? edit.cursorPosition : edit.cursorPosition
        const start = source.indexOf(query, Math.max(0, cursor))
        if (start >= 0) {
            if (mode === "source") selectRange(start, start + query.length)
            else edit.select(start, start + query.length)
        }
        return start < 0 || mode === "source" ? start : doc.visualToSource(start)
    }
    function _plainTextForDisplay(source) {
        let text = source
        if (sectionStyle === "hidden" || sectionStyle === "heading" || sectionStyle === "divider" || sectionStyle === "minimal") {
            const rules = doc.rules
            for (let i = 0; i < rules.length; ++i) {
                const rule = rules[i]
                if ((rule.kind || "section") !== "section" || !rule.marker) continue
                const escaped = rule.marker.replace(/[.*+?^${}()|[\\]\\\\]/g, "\\\\$&")
                text = text.replace(new RegExp("(^|\\\\n)" + escaped + "[^\\\\n]*(?:\\\\n|$)", "g"), "\\n")
            }
        }
        return text
    }
    function _refreshProjection() {
        if (mode === "source") return
        _projecting = true
        edit.text = doc.markdown
        _lastDisplay = edit.text
        _projecting = false
        layoutSerial++
    }

    MarkdownDocument {
        id: doc
        onEdited: root.edited()
        onChanged: root._refreshProjection()
    }
    AnnotationModel { id: annotationModel; document: doc }
    MarkdownRevision { id: revisionModel; document: doc }

    Flickable {
        id: flick
        anchors.fill: parent
        clip: true
        contentWidth: width
        contentHeight: Math.max(height, edit.contentHeight + 70 + root._extraHeight())
        boundsBehavior: Flickable.StopAtBounds
        TextEdit {
            id: edit
            x: 28
            y: 30
            width: flick.width - 56
            height: Math.max(flick.height - 60, implicitHeight)
            text: doc.markdown
            textFormat: root.mode === "source" ? TextEdit.PlainText : TextEdit.MarkdownText
            readOnly: root.mode === "read"
            selectByMouse: true
            persistentSelection: true
            wrapMode: TextEdit.Wrap
            color: root.textColor
            selectionColor: root.selectionColor
            selectedTextColor: root.textColor
            font.family: root.fontFamily
            font.pixelSize: root.fontPixelSize
            onTextChanged: {
                if (root._projecting) { root.layoutSerial++; return }
                if (!readOnly && root.mode === "source") {
                    if (text === doc.markdown) return
                    const old = doc.markdown
                    let prefix = 0
                    while (prefix < old.length && prefix < text.length && old[prefix] === text[prefix]) prefix++
                    let a = old.length, b = text.length
                    while (a > prefix && b > prefix && old[a - 1] === text[b - 1]) { a--; b-- }
                    doc.replace(prefix, a, text.slice(prefix, b))
                } else if (!readOnly && root.mode === "live" && text !== doc.markdown) {
                    const old = doc.markdown
                    let prefix = 0
                    while (prefix < old.length && prefix < text.length && old[prefix] === text[prefix]) prefix++
                    let a = old.length, b = text.length
                    while (a > prefix && b > prefix && old[a - 1] === text[b - 1]) { a--; b-- }
                    doc.replace(prefix, a, text.slice(prefix, b))
                }
                root.layoutSerial++
            }
            onCursorRectangleChanged: root.layoutSerial++
            Keys.onShortcutOverride: event => {
                if (event.key === Qt.Key_B && event.modifiers & Qt.ControlModifier) event.accepted = true
                if (event.key === Qt.Key_I && event.modifiers & Qt.ControlModifier) event.accepted = true
            }
            Keys.onPressed: event => {
                if ((event.modifiers & Qt.ControlModifier) && event.key === Qt.Key_B) { root.toggleBold(); event.accepted = true }
                else if ((event.modifiers & Qt.ControlModifier) && event.key === Qt.Key_I) { root.toggleItalic(); event.accepted = true }
                else if ((event.modifiers & Qt.ControlModifier) && event.key === Qt.Key_Z) { root.undo(); event.accepted = true }
                else if ((event.modifiers & Qt.ControlModifier) && event.key === Qt.Key_Y) { root.redo(); event.accepted = true }
            }
            onLinkActivated: link => Qt.openUrlExternally(link)
        }
        Item {
            id: slots
            x: edit.x
            y: edit.y
            width: edit.width
            height: edit.contentHeight + root._extraHeight()
            z: 1
        }
        AnnotationLayer { id: annotationLayer; parent: slots; editor: root; width: slots.width; height: slots.height }
        RevisionLayer { parent: slots; editor: root; width: slots.width; height: slots.height }
        Label {
            anchors.centerIn: parent
            visible: doc.markdown.length === 0 && root.placeholderText.length > 0
            text: root.placeholderText
            color: "#71817A"
        }
    }

    onModeChanged: {
        _projecting = true
        if (mode === "source" || mode === "read") edit.text = doc.markdown
        else edit.text = doc.markdown
        _lastDisplay = edit.text
        _projecting = false
        layoutSerial++
    }
    onSectionStyleChanged: _refreshProjection()

    function _extraHeight() {
        let total = 0
        for (const key in _slots) total += _slots[key].height
        return total
    }
}
