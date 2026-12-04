.pragma library

function unwrap(response) {
    if (response.code !== 200)
        throw new Error(response.code + (response.message || "操作失败"))
    return response.data
}