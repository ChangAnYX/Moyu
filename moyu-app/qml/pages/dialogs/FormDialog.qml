import QtQuick
import QtQuick.Controls as QQC
import QtQuick.Layouts
import MoyuApp
import DesignKit as DK
DK.Popup {
    id: root
    property string formKind: ""
    property string contextId: ""
    property string heading: ""
    property var fieldSpecs: []
    signal submitted(string kind, var values, string context)

    parent: QQC.Overlay.overlay
    width: Math.min(480, parent ? parent.width - 32 : 480)
    height: Math.min(parent ? parent.height - 32 : 520, Math.max(250, 132 + fieldSpecs.length * 86))
    x: parent ? Math.round((parent.width - width) / 2) : 0
    y: parent ? Math.round((parent.height - height) / 2) : 0
    modal: true
    focus: true
    padding: 0
    closePolicy: QQC.Popup.CloseOnEscape | QQC.Popup.CloseOnPressOutside

    function openFor(kind: string, context: string): void {
        const definition = AppController.formDefinition(kind, context || "");
        if (!definition.fields || definition.fields.length === 0)
            return;
        formKind = kind;
        contextId = context || "";
        heading = definition.heading;
        fieldSpecs = definition.fields;
        open();
    }

    function submit(): void {
        let values = {};
        for (let index = 0; index < fieldSpecs.length; ++index) {
            let field = fields.itemAt(index);
            values[fieldSpecs[index].key] = field ? field.currentText.trim() : "";
        }
        close();
        submitted(formKind, values, contextId);
    }

    contentItem: ColumnLayout {
        spacing: 0
        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: 58
            Layout.leftMargin: 18
            Layout.rightMargin: 13
            Text {
                text: root.heading
                color: DK.Theme.text
                font.pixelSize: 17
                font.bold: true
                Layout.fillWidth: true
            }
            DK.Button {
                text: "×"
                compact: true
                onClicked: root.close()
            }
        }
        Rectangle { Layout.fillWidth: true; Layout.preferredHeight: 1; color: DK.Theme.border }
        DK.ScrollView {
            id: scroll
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.margins: 18
            clip: true
            contentWidth: availableWidth
            ColumnLayout {
                width: scroll.availableWidth - 2
                spacing: 12
                Repeater {
                    id: fields
                    model: root.fieldSpecs
                    delegate: DK.Field {
                        required property var modelData
                        Layout.fillWidth: true
                        label: modelData.label
                        value: modelData.value || ""
                        placeholder: modelData.placeholder || ""
                        multiline: !!modelData.multiline
                        fieldHeight: multiline ? 72 : 40
                    }
                }
            }
        }
        Rectangle { Layout.fillWidth: true; Layout.preferredHeight: 1; color: DK.Theme.border }
        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: 61
            Layout.leftMargin: 18
            Layout.rightMargin: 18
            Text {
                text: "输入后确认保存"
                color: DK.Theme.dim
                font.pixelSize: 11
                Layout.fillWidth: true
            }
            DK.Button { text: "取消"; compact: true; onClicked: root.close() }
            DK.Button { text: "确认"; compact: true; primary: true; onClicked: root.submit() }
        }
    }
}

