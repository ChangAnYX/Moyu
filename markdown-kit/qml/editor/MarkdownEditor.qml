import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import MarkdownKit

Item {
    id: root
    property alias document: doc
    property alias annotations: annotationModel
    property alias revision: revisionModel
    // 单一富文本编辑表面；Markdown 原文由 document.markdown 持有。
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
    property int _projectionSerial: 0
    readonly property int selectionStart: {
        const projection = _projectionSerial
        return doc.visualToSource(edit.selectionStart)
    }
    readonly property int selectionEnd: {
        const projection = _projectionSerial
        return doc.selectionLimit(edit.selectionStart, edit.selectionEnd)
    }
    property color textColor: "#243632"
    property color selectionColor: "#CBE7DE"
    property string fontFamily: "Noto Serif CJK SC, Songti SC, SimSun, serif"
    property int fontPixelSize: 18
    property var _slots: ({})
    readonly property string formatContext: {
        const version = doc.revision
        const projection = _projectionSerial
        return commands.typingMarker || doc.formatContext(edit.cursorPosition)
    }
    property bool showMarkdownMarkers: false

    signal edited()
    signal imagePasteRequested(var image)
    function insertImage(url) { return command("insertImage",String(url)) }
    function resizeImage(width) { return command("resizeImage",String(width)) }
    signal annotationRequested(int start, int end)

    function reserve(key, sourcePos, height) {
        const old = _slots[key]
        if (height <= 0 ? !old : old && old.position === sourcePos && old.height === height) return
        const next = Object.assign({}, _slots)
        if (height <= 0) delete next[key]
        else next[key] = ({ position: sourcePos, height: height })
        _slots = next
        Qt.callLater(_layoutSlots)
    }
    function _layoutSlots() {
        const gaps = {}
        for (const key in _slots) {
            const slot = _slots[key]
            const end = doc.paragraphEnd(slot.position)
            gaps[end] = (gaps[end] || 0) + slot.height
        }
        doc.setDecorations(gaps, annotationLayer.underlines())
        layoutSerial++
    }
    function rectAt(sourcePos) {
        const p = Math.max(0, Math.min(doc.sourceToVisual(sourcePos), edit.length))
        const r = edit.positionToRectangle(p)
        return Qt.rect(r.x, r.y, r.width, r.height)
    }
    function slotY(key) {
        const slot = _slots[key]
        if (!slot) return 0
        const end = doc.paragraphEnd(slot.position)
        const r = rectAt(end)
        let offset = 0
        for (const k in _slots) {
            const s = _slots[k]
            if (k === key) break
            if (doc.paragraphEnd(s.position) === end) offset += s.height
        }
        return r.y + r.height + offset
    }
    function scrollToPosition(pos) {
        const r = rectAt(pos)
        flick.contentY = Math.max(0, Math.min(flick.contentHeight - flick.height, r.y - 70))
    }
    function scrollToNode(id) {
        const n = doc.nodeById(id)
        if (!n.id) return false
        scrollToPosition(n.start)
        return true
    }
    function selectNode(id) {
        const n = doc.nodeById(id)
        if (!n.id) return false
        // Keep the header active so its hidden marker is included in the selection.
        selectRange(n.end, n.start)
        scrollToPosition(n.start)
        return true
    }
    function selectRange(start, end) {
        edit.forceActiveFocus()
        doc.selectSource(start, end)
    }
    function syncCursor() {
        const cursor = edit.cursorPosition
        const anchor = cursor === edit.selectionStart ? edit.selectionEnd : edit.selectionStart
        doc.syncCursor(anchor, cursor, edit.activeFocus || search.activeFocus, !showMarkdownMarkers)
    }
    function requestAnnotation() {
        if (edit.inputMethodComposing) return false
        const range = annotationModel.anchorRange(selectionStart, selectionEnd)
        if (range.start === undefined) return false
        annotationRequested(range.start, range.end)
        return !!annotationLayer.request(range.start, range.end)
    }
    function focusEditor() { edit.forceActiveFocus() }
    function openThread(id) { return annotationLayer.openThread(id) }
    function undo() { return doc.undo() }
    function redo() { return doc.redo() }
    function command(name, value) {
        if (edit.inputMethodComposing) return false
        syncCursor()
        return commands.run(name, edit.selectionStart, edit.selectionEnd, edit.cursorPosition, value || "")
    }
    function toggleBold() { return command("format", "**") }
    function toggleItalic() { return command("format", "*") }
    function toggleStrike() { return command("format", "~~") }
    function toggleBlockQuote() { return command("block", "> ") }
    function toggleBulletList() { return command("block", "- ") }

    function insertScene(title) {
        const source = doc.visualToSource(edit.cursorPosition)
        const prefix = source > 0 && !doc.markdown.slice(0, source).endsWith("\n\n") ? "\n\n" : ""
        doc.replace(source, source, prefix + "%% " + title + "\n\n")
        selectRange(source + prefix.length + 3 + title.length + 2, source + prefix.length + 3 + title.length + 2)
    }

    function openSearch(replacing) {
        search.open(replacing, doc.markdown.slice(selectionStart,selectionEnd))
    }
    function _find(query, previous) {
        if (search.visible) search.query = query
        doc.setSearch(query)
        const pos = doc.findMatch(previous ? selectionStart : selectionEnd, previous)
        if (pos >= 0) {
            doc.selectSource(pos,pos + query.length)
            scrollToPosition(pos)
        }
        if (!search.visible) doc.setSearch("")
        return pos
    }
    function findNext(query) { return _find(query,false) }
    function findPrevious(query) { return _find(query,true) }
    function _replace(query, value, all) {
        if (!query || edit.inputMethodComposing) return 0
        if (search.visible) search.query = query
        doc.setSearch(query)
        const pos = all ? -1 : doc.findMatch(selectionStart,false)
        const count = (all || pos >= 0) ? doc.replaceMatches(pos,value,selectionStart,selectionEnd) : 0
        if (!all && count) findNext(query)
        if (!search.visible) doc.setSearch("")
        return count
    }
    function replaceNext(query, value) { return _replace(query,value,false) }
    function replaceAll(query, value) { return _replace(query,value,true) }

    MarkdownDocument {
        id: doc
        onEdited: root.edited()
        onChanged: {
            root.layoutSerial++
            if (search.visible) search.refresh()
            if (Object.keys(root._slots).length) Qt.callLater(root._layoutSlots)
        }
        onProjectionChanged: {
            root._projectionSerial++
            root.layoutSerial++
        }
        onSelectionRequested: (anchor, cursor) => edit.select(anchor, cursor)
        onReset: {
            commands.clearTyping()
            edit.cursorPosition = 0
            root.syncCursor()
        }
    }
    MarkdownEditController {
        id: commands
        document: doc
        onImagePasteRequested: image => root.imagePasteRequested(image)
    }
    MarkdownInputHandler { id: input; editor: root; surface: edit }
    AnnotationModel { id: annotationModel; document: doc }
    MarkdownRevision { id: revisionModel; document: doc }

    MarkdownSearchBar {
        id: search
        editor: root
        width: root.width
        onClosed: edit.forceActiveFocus()
    }
    Flickable {
        id: flick
        anchors.fill: parent
        anchors.topMargin: search.height
        clip: true
        contentWidth: width
        contentHeight: Math.max(height, slots.height + 70)
        boundsBehavior: Flickable.StopAtBounds
        TextEdit {
            id: edit
            x: 28
            y: 30
            width: flick.width - 56
            height: Math.max(flick.height - 60, implicitHeight)
            objectName: "markdownSurface"
            onWidthChanged: root.layoutSerial++
            onContentHeightChanged: root.layoutSerial++
            textFormat: TextEdit.MarkdownText
            readOnly: false
            activeFocusOnPress: true
            focus: true
            selectByMouse: true
            persistentSelection: true
            wrapMode: TextEdit.Wrap
            color: root.textColor
            selectionColor: root.selectionColor
            selectedTextColor: root.textColor
            font.family: root.fontFamily
            font.pixelSize: root.fontPixelSize
            onInputMethodComposingChanged: {
                doc.setComposing(inputMethodComposing)
                if (!inputMethodComposing) Qt.callLater(root.syncCursor)
            }
            onActiveFocusChanged: Qt.callLater(root.syncCursor)
            onCursorPositionChanged: {
                commands.clearTyping()
                // Let TextEdit finish updating the selection before mapping its endpoints.
                Qt.callLater(root.syncCursor)
            }
            onCursorRectangleChanged: {
                root.layoutSerial++
                if (!activeFocus || inputMethodComposing) return
                const top = y + cursorRectangle.y
                const bottom = top + cursorRectangle.height
                if (top < flick.contentY) flick.contentY = Math.max(0, top - 12)
                else if (bottom > flick.contentY + flick.height)
                    flick.contentY = bottom - flick.height + 12
            }
            Keys.onShortcutOverride: event => {
                if (!inputMethodComposing && input.shortcut(event)) event.accepted = true
            }
            Keys.onPressed: event => {
                if (event.key === Qt.Key_Escape && search.visible && !inputMethodComposing) {
                    search.dismiss()
                    event.accepted = true
                } else input.handle(event)
            }
            onLinkActivated: link => Qt.openUrlExternally(link)
            Component.onCompleted: doc.attachTextDocument(textDocument)
        }
        Item {
            id: slots
            x: edit.x
            y: edit.y
            width: edit.width
            height: root._layoutHeight()
            z: 1
        }
        AnnotationLayer {
            id: annotationLayer
            parent: slots
            editor: root
            width: slots.width
            height: slots.height
            viewportTop: flick.contentY - slots.y
            viewportHeight: flick.height
            z: 2
        }
        RevisionLayer { parent: slots; editor: root; width: slots.width; height: slots.height }
        Label {
            anchors.centerIn: parent
            visible: doc.markdown.length === 0 && root.placeholderText.length > 0
            text: root.placeholderText
            color: "#71817A"
        }
    }

    onShowMarkdownMarkersChanged: syncCursor()
    Label {
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: 5
        visible: edit.activeFocus && text.length > 0 && !edit.inputMethodComposing
        text: root.formatContext
        color: "#56736B"
        font.pixelSize: 11
        width: Math.min(implicitWidth, root.width / 2)
        elide: Text.ElideRight
    }

    function _layoutHeight() {
        const serial = layoutSerial
        let bottom = edit.contentHeight
        for (const key in _slots) bottom = Math.max(bottom, slotY(key) + _slots[key].height)
        return bottom
    }
}
