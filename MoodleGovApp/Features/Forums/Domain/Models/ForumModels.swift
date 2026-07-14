import Foundation

struct ForumDiscussionReplies: Decodable {
    let posts: [ForumPost]
    let forumId: Int?
    let courseId: Int?
    let warnings: [String]?

    enum CodingKeys: String, CodingKey {
        case posts
        case forumId = "forumid"
        case courseId = "courseid"
        case warnings
    }
}

struct ForumPost: Decodable, Identifiable {
    let id: Int
    let subject: String?
    let replySubject: String?
    let message: String?
    let author: ForumPostAuthor?
    let discussionId: Int?
    let hasParent: Bool?
    let parentId: Int?
    let timeCreated: Int?
    let canReply: Bool

    enum CodingKeys: String, CodingKey {
        case id, subject, message, author
        case replySubject = "replysubject"
        case discussionId = "discussionid"
        case hasParent = "hasparent"
        case parentId = "parentid"
        case timeCreated = "timecreated"
        case capabilities
    }

    private struct Capabilities: Decodable { let reply: Bool? }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(Int.self, forKey: .id)
        subject = try? c.decodeIfPresent(String.self, forKey: .subject)
        replySubject = try? c.decodeIfPresent(String.self, forKey: .replySubject)
        message = try? c.decodeIfPresent(String.self, forKey: .message)
        author = try? c.decodeIfPresent(ForumPostAuthor.self, forKey: .author)
        discussionId = try? c.decodeIfPresent(Int.self, forKey: .discussionId)
        hasParent = try? c.decodeIfPresent(Bool.self, forKey: .hasParent)
        parentId = try? c.decodeIfPresent(Int.self, forKey: .parentId)
        timeCreated = try? c.decodeIfPresent(Int.self, forKey: .timeCreated)
        let capabilities = (try? c.decodeIfPresent(Capabilities.self, forKey: .capabilities)) ?? nil
        canReply = capabilities?.reply ?? true
    }

    init(id: Int, subject: String?, replySubject: String?, message: String?, author: ForumPostAuthor?, discussionId: Int?, hasParent: Bool?, parentId: Int?, timeCreated: Int?, canReply: Bool) {
        self.id = id; self.subject = subject; self.replySubject = replySubject; self.message = message; self.author = author; self.discussionId = discussionId; self.hasParent = hasParent; self.parentId = parentId; self.timeCreated = timeCreated; self.canReply = canReply
    }
}

struct ForumPostAuthor: Decodable {
    let id: Int?
    let fullname: String?
    let profileImage: String?

    enum CodingKeys: String, CodingKey { case id, fullname, urls }
    private struct URLs: Decodable { let profileimage: String? }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try? c.decodeIfPresent(Int.self, forKey: .id)
        fullname = try? c.decodeIfPresent(String.self, forKey: .fullname)
        let urls = (try? c.decodeIfPresent(URLs.self, forKey: .urls)) ?? nil
        profileImage = urls?.profileimage
    }

    init(id: Int?, fullname: String?, profileImage: String?) { self.id = id; self.fullname = fullname; self.profileImage = profileImage }
}
