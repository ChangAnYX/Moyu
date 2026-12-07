function formDefinition(kind, context, versionLabel) {
    if (kind === "character") return {
        heading: qsTr("新建人物"),
        fields: [{ key: "name", label: qsTr("姓名") },
                 { key: "role", label: qsTr("角色类型") }]
    }
    if (kind === "lore") return {
        heading: qsTr("新建设定"),
        fields: [{ key: "name", label: qsTr("设定名称") },
                 { key: "category", label: qsTr("分类") }]
    }
    if (kind === "volume") return {
        heading: qsTr("新建卷"),
        fields: [{ key: "title", label: qsTr("卷名"),
                   placeholder: qsTr("输入卷名") }]
    }
    if (kind === "chapter") return {
        heading: qsTr("新建章节"),
        fields: [{ key: "title", label: qsTr("章节标题"),
                   placeholder: qsTr("输入章节标题") }]
    }
    if (kind === "version") return {
        heading: qsTr("标记当前版本"),
        fields: [{ key: "label", label: qsTr("版本名称"),
                   placeholder: qsTr("输入版本名称") }]
    }
    if (kind === "rename-version") return {
        heading: qsTr("重命名版本"),
        fields: [{ key: "label", label: qsTr("版本名称"), value: versionLabel || "" }]
    }
    if (kind !== "project") return { fields: [] }
    return {
        heading: qsTr("新建项目"),
        fields: [
            { key: "title", label: qsTr("书名"), placeholder: qsTr("输入作品名称") },
            { key: "genre", label: qsTr("类型"), placeholder: qsTr("例如：科幻") },
            { key: "volume_title", label: qsTr("首卷名称"), value: qsTr("第一卷") }
        ]
    }
}

function confirmDefinition(kind) {
    if (kind === "remove-lore") return {
        heading: qsTr("删除设定"), message: qsTr("删除设定及其关联关系？") }
    if (kind === "remove-volume") return {
        heading: qsTr("删除卷"), message: qsTr("仅可删除不含章节的卷。") }
    if (kind === "restore-version") return {
        heading: qsTr("恢复版本"), message: qsTr("将当前正文保存为快照后恢复所选版本？") }
    if (kind === "remove-project") return {
        heading: qsTr("删除项目"), message: qsTr("将永久删除项目及其内容。") }
    if (kind === "archive-project") return {
        heading: qsTr("归档项目"), message: qsTr("归档后可在归档列表恢复。") }
    return ({})
}
