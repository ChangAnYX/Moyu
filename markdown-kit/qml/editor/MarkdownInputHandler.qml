import QtQuick

QtObject {
    required property var editor
    required property var surface

    function shortcut(e) {
        if (e.key === Qt.Key_M && e.modifiers === (Qt.ControlModifier | Qt.AltModifier)) return "annotate"
        if (!(e.modifiers & Qt.ControlModifier) || (e.modifiers & Qt.AltModifier)) return ""
        if (e.key >= Qt.Key_1 && e.key <= Qt.Key_6) return "heading"
        switch (e.key) {
        case Qt.Key_F: return "find"
        case Qt.Key_H: return "replace"
        case Qt.Key_Insert: return e.modifiers & Qt.ShiftModifier ? "insertColumn" : ""
        case Qt.Key_Delete: return e.modifiers & Qt.ShiftModifier ? "deleteColumn" : ""
        case Qt.Key_Backspace: return e.modifiers & Qt.ShiftModifier ? "deleteRow" : ""
        case Qt.Key_B: return "bold"
        case Qt.Key_I: return "italic"
        case Qt.Key_QuoteLeft: return "code"
        case Qt.Key_S: return e.modifiers & Qt.ShiftModifier ? "strike" : ""
        case Qt.Key_Z: return e.modifiers & Qt.ShiftModifier ? "redo" : "undo"
        case Qt.Key_Y: return "redo"
        case Qt.Key_QuoteDbl: return "quote"
        case Qt.Key_L: return "list"
        case Qt.Key_C: return "copy"
        case Qt.Key_X: return "cut"
        case Qt.Key_V: return "paste"
        case Qt.Key_Return:
        case Qt.Key_Enter: return e.modifiers & Qt.ShiftModifier ? "insertRow" : "task"
        }
        return ""
    }
    function handle(e) {
        if (surface.inputMethodComposing) return
        const action = shortcut(e)
        if (action) {
            e.accepted = true
            switch (action) {
            case "annotate": editor.requestAnnotation(); break
            case "find": editor.openSearch(false); break
            case "replace": editor.openSearch(true); break
            case "heading": editor.command("heading", "#".repeat(e.key - Qt.Key_0) + " "); break
            case "bold": editor.toggleBold(); break
            case "italic": editor.toggleItalic(); break
            case "code": editor.command("format", "`"); break
            case "strike": editor.toggleStrike(); break
            case "quote": editor.toggleBlockQuote(); break
            case "list": editor.toggleBulletList(); break
            case "undo": editor.undo(); break
            case "redo": editor.redo(); break
            default: editor.command(action)
            }
            return
        }
        if (e.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier)) return
        if (e.key === Qt.Key_Tab || e.key === Qt.Key_Backtab) {
            e.accepted = editor.command(e.key === Qt.Key_Backtab || (e.modifiers & Qt.ShiftModifier)
                                        ? "previousCell" : "nextCell")
            return
        }
        if (e.key === Qt.Key_Backspace) editor.command("backspace")
        else if (e.key === Qt.Key_Delete) editor.command("delete")
        else if (e.key === Qt.Key_Enter || e.key === Qt.Key_Return) editor.command("enter")
        else if (e.text && e.text.charCodeAt(0) >= 32 && e.text.charCodeAt(0) !== 127)
            editor.command("input", e.text)
        else return
        e.accepted = true
    }
}
