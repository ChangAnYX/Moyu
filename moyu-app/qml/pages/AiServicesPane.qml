import QtQuick
import QtQuick.Controls as QQC
import QtQuick.Layouts
import MoyuApp

Rectangle {
    id: root
    color: AppTheme.surface
    property var rows: ChatController.providers
    property string selectedId: ""
    property string errorMessage: ""
    property var selected: rows.find(row => row.id === selectedId) || null

    function selectRow(row) {
        selectedId = row.id
        vendor.text = row.vendorName || ""
        adapter.text = row.adapterType || "openai_compatible"
        baseUrl.text = row.baseUrl || ""
        modelName.text = row.selectedModel || ""
        timeout.text = String(row.timeoutMs || 60000)
        key.text = ""
    }
    function clearEditor() {
        selectedId = ""
        vendor.text = ""; adapter.text = "openai_compatible"; baseUrl.text = ""
        modelName.text = ""; timeout.text = "60000"; key.text = ""
    }
    function save() {
        const old = selected || {}
        const response = ChatController.saveProvider({ id: selectedId,
            vendorName: vendor.text.trim(), adapterType: adapter.text.trim(),
            baseUrl: baseUrl.text.trim(), selectedModel: modelName.text.trim(),
            timeoutMs: Number(timeout.text) || 60000,
            keyRef: old.keyRef || "", keySecret: key.text, isEnabled: true, isDefault: !!old.isDefault,
            createdAtMs: old.createdAtMs || Date.now() })
        if (response.code !== 200) { errorMessage = response.message; return }
        selectedId = response.data.id
        errorMessage = ""
    }
    RowLayout {
        anchors.fill: parent
        anchors.margins: AppTheme.spacingXl
        spacing: AppTheme.spacingXl
        ColumnLayout {
            Layout.preferredWidth: 260
            Layout.fillHeight: true
            QQC.Button { text: qsTr("新建服务"); onClicked: root.clearEditor() }
            ListView {
                Layout.fillWidth: true; Layout.fillHeight: true
                model: root.rows
                delegate: QQC.ItemDelegate {
                    width: ListView.view.width
                    text: modelData.vendorName + " · " + (modelData.selectedModel || qsTr("未选择模型"))
                    highlighted: modelData.id === root.selectedId
                    onClicked: root.selectRow(modelData)
                }
            }
        }
        ColumnLayout {
            Layout.fillWidth: true; Layout.fillHeight: true
            spacing: AppTheme.spacingMd
            Text { text: qsTr("AI 服务"); color: AppTheme.textPrimary; font.pixelSize: AppTheme.fontSizeHeadline; font.bold: true }
            QQC.Label { text: qsTr("厂商名称") }
            QQC.TextField { id: vendor; Layout.fillWidth: true; placeholderText: qsTr("例如：OpenAI、DeepSeek 或本地模型") }
            QQC.Label { text: qsTr("适配器类型") }
            QQC.TextField { id: adapter; Layout.fillWidth: true; text: "openai_compatible" }
            QQC.Label { text: qsTr("Base URL") }
            QQC.TextField { id: baseUrl; Layout.fillWidth: true; placeholderText: "https://api.example.com/v1" }
            QQC.Label { text: qsTr("模型名称") }
            QQC.TextField { id: modelName; Layout.fillWidth: true; placeholderText: qsTr("从服务商模型列表中选择或填写") }
            QQC.Label { text: qsTr("API Key（不会写入数据库）") }
            QQC.TextField { id: key; Layout.fillWidth: true; echoMode: TextInput.Password }
            QQC.Label { text: qsTr("请求超时（毫秒）") }
            QQC.TextField { id: timeout; Layout.fillWidth: true; text: "60000"; inputMethodHints: Qt.ImhDigitsOnly }
            RowLayout {
                QQC.Button { text: qsTr("保存"); enabled: vendor.text.trim() && baseUrl.text.trim() && modelName.text.trim(); onClicked: root.save() }
                QQC.Button { text: qsTr("删除"); enabled: !!root.selected; onClicked: { ChatController.removeProvider(root.selectedId); root.clearEditor() } }
                QQC.Button { text: qsTr("设为默认"); enabled: !!root.selected; onClicked: ChatController.setDefaultProvider(root.selectedId) }
            }
            QQC.Label { text: root.errorMessage; color: AppTheme.errorColor; wrapMode: Text.Wrap; Layout.fillWidth: true }
            Item { Layout.fillHeight: true }
        }
    }
}
