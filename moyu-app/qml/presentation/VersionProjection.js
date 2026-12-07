function versions(rows) {
    return rows.map(row => ({ itemId: row.id,
        title: row.label || qsTr("未命名版本"),
        subtitle: new Date(Number(row.created_at_ms)).toLocaleString(),
        kind: row.kind, record: Object.assign({}, row, { wordCount: row.word_count }) }))
}

function diffRows(result) {
    if (!result?.left_id) return []
    const left = (result.left_body || "").split("\n")
    const right = (result.right_body || "").split("\n")
    const rows = []
    for (let index = 0; index < Math.max(left.length, right.length); ++index)
        rows.push({ record: { left: left[index] || "", right: right[index] || "",
            leftKind: left[index] === right[index] ? "same" : "removed",
            rightKind: left[index] === right[index] ? "same" : "added" } })
    return rows
}
