import Foundation

struct APIResponse<T: Decodable>: Decodable {
    let data: T?
    let success: Bool?
    let message: String?
}
