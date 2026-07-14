import Foundation

/// Lightweight model for decoding `lesson.nativePayload` when the native
/// activity is a forum. The JSON shape varies between servers; this decoder
/// attempts to be permissive and map commonly-used fields into a stable
/// structure the UI expects.
//struct ForumNativePayload: Decodable {
//    let discussions: [ForumDiscussion]
//    let actions: [String]
//
//    enum CodingKeys: String, CodingKey {
//        case discussions
//        case actions
//    }
//}

struct ForumDiscussion: Decodable, Identifiable {
    let id: String
    let displayTitle: String
    let messageText: String?

    enum CodingKeys: String, CodingKey {
        case discussion
        case postid
        case name
        case subject
        case message
        case text
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let discussionNum = try? c.decodeIfPresent(Int.self, forKey: .discussion)
        let postIdNum = try? c.decodeIfPresent(Int.self, forKey: .postid)
        let name = try? c.decodeIfPresent(String.self, forKey: .name)
        let subject = try? c.decodeIfPresent(String.self, forKey: .subject)
        let message = try? c.decodeIfPresent(String.self, forKey: .message)
        let text = try? c.decodeIfPresent(String.self, forKey: .text)

        if let d = discussionNum { id = String(d) }
        else if let p = postIdNum { id = String(p) }
        else if let n = name { id = String(n.hashValue) }
        else { id = UUID().uuidString }

        displayTitle = name ?? subject ?? "Discussion"
        messageText = message ?? text
    }
}
