// AppResult.swift

import Foundation

enum AppResult<T> {
    case success(T)
    case failure(AppError)
    case loading
}

enum AppError: Error, LocalizedError {
    case networkError(String)
    case unauthorized
    case notFound
    case serverError(Int)
    case decodingError
    case moodleError(String)     // Moodle returned { exception, errorcode, message }
    case configurationError(String)
    case unknown

    var errorDescription: String? {
        switch self {
        case .networkError(let msg):       return msg
        case .unauthorized:                return "Session expired. Please log in again."
        case .notFound:                    return "Resource not found."
        case .serverError(let code):       return "Server error (\(code))."
        case .decodingError:               return "Failed to parse server response."
        case .moodleError(let msg):        return msg
        case .configurationError(let msg): return msg
        case .unknown:                     return "An unknown error occurred."
        }
    }
}
