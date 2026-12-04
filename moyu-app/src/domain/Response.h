#pragma once

enum class ResponseCode : int {
    Ok = 200,
    BadRequest = 400,
    NotFound = 404,
    StorageError = 500
};
