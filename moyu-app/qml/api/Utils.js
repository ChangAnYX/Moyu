.pragma library

function apiError(code, message, data) {
    const error = new Error(message || "API request failed")
    error.code = code
    error.data = data
    return error
}

function unwrap(response) {
    if (!response || !Number.isInteger(response.code))
        throw apiError(500, "Invalid API response")
    if (response.code !== 200)
        throw apiError(response.code, response.message || "API request failed", response.data)
    return response.data
}

function userMessage(error, fallback, messages) {
    if (error && messages && Object.prototype.hasOwnProperty.call(messages, error.code))
        return messages[error.code]
    return fallback
}
