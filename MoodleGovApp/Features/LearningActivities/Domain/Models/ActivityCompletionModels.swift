import Foundation

struct ActivityCompletionCriterion: Codable, Identifiable {
    var id: String { key }

    let key: String
    let label: String
    let type: String
    let prefix: String
    let status: Int
    let met: Bool
}

struct ActivityCompletionInfo: Codable {
    let hasCompletion: Bool
    let tracking: String
    let state: Int
    let stateLabel: String
    let isComplete: Bool
    let isFailed: Bool
    let isIncomplete: Bool
    let criteriaHeading: String
    let criteria: [ActivityCompletionCriterion]
}

struct GenericActivityProcessResult: Codable {
    let success: Bool?
    let status: Bool?
    let message: String?
    let result: String?
}

struct LessonMediaFile: Codable, Identifiable {
    var id: String { url ?? filename ?? UUID().uuidString }
    let filename: String?
    let url: String?
    let mimetype: String?
    let mediaKind: String?
    let filesize: Int?
}

struct ActivityCompletionWarning: Codable {
    let item: String?
    let itemId: Int?
    let warningCode: String?
    let message: String?
}

struct ActivityCompletionResult: Codable {
    let success: Bool
    let status: Bool?
    let cmid: Int
    let isCompleted: Bool
    let moduleProgressPercent: Int
    let courseProgressPercent: Int
    let message: String?
    let warnings: [ActivityCompletionWarning]
}
