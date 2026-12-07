import QtQuick
import QtQuick.Controls as QQC
import QtQuick.Layouts
import MoyuApp
import DesignKit as DK
import "../../presentation/FormSpecs.js" as FormSpecs

DK.Popup {
    modalScrimColor: AppTheme.scrim
    modelessScrimColor: AppTheme.scrimModeless
    id: root
    property string formKind: ""
    property string contextId: ""
    property string heading: ""
    property string errorMessage: ""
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

    function openFor(kind: string, context: string, versionLabel: string): void {
        const definition = FormSpecs.formDefinition(kind, context || "", versionLabel || "");
        if (!definition.fields || definition.fields.length === 0)
            return;
        formKind = kind;
        contextId = context || "";
        heading = definition.heading;
        errorMessage = "";
        fieldSpecs = definition.fields;
        open();
    }

    function submit(): void {
        let values = {};
        for (let index = 0; index < fieldSpecs.length; ++index) {
            let fieldLoader = fields.itemAt(index);
            let field = fieldLoader ? fieldLoader.item : null;
            values[fieldSpecs[index].key] = field ? field.currentText.trim() : "";
        }
        errorMessage = "";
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
                color: AppTheme.text
                font.pixelSize: 17
                font.bold: true
                Layout.fillWidth: true
            }
            CompactButton {
                iconName: "cancel"
                onClicked: root.close()
            }
        }
        Rectangle { Layout.fillWidth: true; Layout.preferredHeight: 1; color: AppTheme.border }
        DK.ScrollView {
            id: scroll
            scrollBarEdgeItem: root.contentItem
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
                    delegate: Loader {
                        id: fieldLoader
                        required property var modelData
                        Layout.fillWidth: true
                        sourceComponent: modelData.multiline ? multiLineField : singleLineField

                        Component {
                            id: singleLineField
                            FieldSingleLine {
                                label: fieldLoader.modelData.label
                                value: fieldLoader.modelData.value || ""
                                placeholder: fieldLoader.modelData.placeholder || ""
                                fieldHeight: 40
                            }
                        }
                        Component {
                            id: multiLineField
                            FieldMultiLine {
                                label: fieldLoader.modelData.label
                                value: fieldLoader.modelData.value || ""
                                placeholder: fieldLoader.modelData.placeholder || ""
                                fieldHeight: 72
                            }
                        }
                    }
                }
            }
        }
        Rectangle { Layout.fillWidth: true; Layout.preferredHeight: 1; color: AppTheme.border }
        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: 61
            Layout.leftMargin: 18
            Layout.rightMargin: 18
            Text {
                text: root.errorMessage || qsTr("输入后确认保存")
                color: root.errorMessage ? AppTheme.dangerText : AppTheme.dim
                font.pixelSize: 11
                Layout.fillWidth: true
                wrapMode: Text.Wrap
            }
            CompactButton { text: qsTr("取消"); onClicked: root.close() }
            CompactButton { text: qsTr("确认"); primary: true; onClicked: root.submit() }
        }
    }
}

