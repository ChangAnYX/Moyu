function outlineRows(volumes, chapters, search, volumeFilterIndex, collapsedVolumes) {
    const needle = (search || "").toLocaleLowerCase()
    const rows = []
    for (const volume of volumes) {
        if (volumeFilterIndex > 0 && volumes[volumeFilterIndex - 1]?.id !== volume.id)
            continue
        const members = chapters.filter(row => row.volume_id === volume.id
            && (!needle || (row.title + " " + (row.summary || "") + " "
                + (row.body || "") + " " + row.number)
                .toLocaleLowerCase().includes(needle)))
        rows.push({ itemId: volume.id, title: volume.title, kind: "section",
            record: { meta: members.length, collapsed: !!collapsedVolumes[volume.id] } })
        if (!collapsedVolumes[volume.id]) {
            for (const chapter of members)
                rows.push({ itemId: chapter.id, title: chapter.title, kind: "chapter",
                    record: Object.assign({}, chapter, {
                        groupEnd: chapter === members[members.length - 1] }) })
        }
    }
    return rows
}
