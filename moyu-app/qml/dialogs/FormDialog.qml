import QtQuick
import QtQuick.Controls as QQC
import QtQuick.Layouts
import MoyuApp
import DesignKit as DK
import "FormSpecs.js" as FormSpecs

DK.Popup {
    modalScrimColor: AppTheme.scrim
    modelessScrimColor: AppTheme.scrimSoft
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
    padding: AppTheme.spacingNone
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
        spacing: AppTheme.spacingNone
        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: 58
            Layout.leftMargin: AppTheme.spacingLg
            Layout.rightMargin: AppTheme.spacingMd
            Text {
                text: root.heading
                color: AppTheme.textPrimary
                font.pixelSize: AppTheme.fontSizeTitle2
                font.bold: true
                Layout.fillWidth: true
            }
            CompactButton {
                iconName: "cancel"
                onClicked: root.close()
            }
        }
        Rectangle { Layout.fillWidth: true; Layout.preferredHeight: AppTheme.dividerWidth; color: AppTheme.outlineVariant }
        DK.ScrollView {
            id: scroll
            scrollBarEdgeItem: root.contentItem
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.margins: AppTheme.spacingLg
            clip: true
            contentWidth: availableWidth
            ColumnLayout {
                width: scroll.availableWidth - 2
                spacing: AppTheme.spacingMd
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
        Rectangle { Layout.fillWidth: true; Layout.preferredHeight: AppTheme.dividerWidth; color: AppTheme.outlineVariant }
        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: 61
            Layout.leftMargin: AppTheme.spacingLg
            Layout.rightMargin: AppTheme.spacingLg
            Text {
                text: root.errorMessage || qsTr("输入后确认保存")
                color: root.errorMessage ? AppTheme.errorColor : AppTheme.textTertiary
                font.pixelSize: AppTheme.fontSizeBodySmall
                Layout.fillWidth: true
                wrapMode: Text.Wrap
            }
            CompactButton { text: qsTr("取消"); onClicked: root.close() }
            CompactButton { text: qsTr("确认"); primary: true; onClicked: root.submit() }
        }
    }
}

