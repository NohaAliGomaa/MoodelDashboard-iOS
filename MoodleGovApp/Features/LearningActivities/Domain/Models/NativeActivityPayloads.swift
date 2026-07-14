import SwiftUI
import Foundation
import UIKit
import AVKit
import WebKit

// MARK: - Native activity payloads

struct AnyActivityPayload: Decodable {
    let type: String?
    let actions: [String]?
    let html: String?
    let javascript: String?
    let contentformat: Int?
    let inlineOnly: Bool?
    let chapters: [NativeBookChapter]?
    let files: [NativeFolderFile]?
    let entries: [NativeGlossaryEntry]?
    let sessions: [NativeAttendanceSession]?
    let statuses: [NativeAttendanceStatus]?
    let messages: [NativeChatMessage]?
    let discussions: [NativeForumDiscussion]?
    let users: [NativeChatUser]?
    let subwikis: [NativeWikiSubwiki]?
    let pages: [NativeWikiPage]?
    let launchEndpoint: String?
    let toolUrl: String?
    let webviewFallback: Bool?
    let error: String?
    let externalUrl: String?
    let userPlan: NativeWorkshopPlanWrapper?
    let quizid: Int?
    let questions: [NativeRealtimeQuizQuestion]?
    let note: String?

    enum CodingKeys: String, CodingKey {
        case type, actions, html, javascript, contentformat, chapters, files, entries, sessions, statuses, messages, discussions, users, subwikis, pages, error, quizid, questions, note
        case externalUrl = "external_url"
        case inlineOnly = "inline_only"
        case launchEndpoint = "launch_endpoint"
        case toolUrl = "toolurl"
        case webviewFallback = "webview_fallback"
        case userPlan = "user_plan"
    }
}

// Native lesson page wrapper (some servers return a wrapper containing `page`)
struct NativeLessonPageWrapper: Decodable, Identifiable {
    var id: Int { page.idInt ?? page.id.hashValue }
    let page: NativeLessonPage
    enum CodingKeys: String, CodingKey { case page }
}

struct NativeLessonPage: Decodable {
    let id: String
    let lessonid: String?
    let prevpageid: String?
    let nextpageid: String?
    let qtype: String?
    let qoption: String?
    let layout: String?
    let display: String?
    let displayinmenublock: Bool?
    let type: Int?
    let typeid: String?
    let typestring: String?
    let timecreated: String?
    let timemodified: String?
    let title: String?
    let contents: String?
    let contentsformat: Int?

    var idInt: Int? { Int(id) }
    enum CodingKeys: String, CodingKey {
        case id, lessonid, prevpageid, nextpageid, qtype, qoption, layout, display, displayinmenublock, type, typeid, typestring, timecreated, timemodified, title, contents, contentsformat
    }
}

struct NativeBookChapter: Decodable, Identifiable { let id: Int; let title: String?; let pagenum: Int?; let html: String?; let webviewUrl: String?; enum CodingKeys: String, CodingKey { case id, title, pagenum, html; case webviewUrl = "webview_url" } }

struct NativeFolderFile: Decodable, Identifiable { var id: String { url ?? filename ?? name ?? UUID().uuidString }; let filename: String?; let name: String?; let url: String?; let mimetype: String?; let filesize: Int? }

struct NativeGlossaryEntry: Decodable, Identifiable { let id: String; let concept: String?; let definition: String?; let userfullname: String?; let attachments: [NativeFolderFile]? }

struct NativeAttendanceSession: Decodable, Identifiable { let id: String; let description: String?; let sessdate: String?; let studentscanmark: String?; let userStatusSet: Bool?; enum CodingKeys: String, CodingKey { case id, description, sessdate, studentscanmark; case userStatusSet = "user_status_set" } }

struct NativeAttendanceStatus: Decodable, Identifiable { let id: String; let acronym: String?; let description: String? }

struct NativeChatMessage: Decodable, Identifiable { let id: String; let userid: String?; let message: String?; let timestamp: String? }

struct NativeChatUser: Decodable, Identifiable { var id: String { userid ?? UUID().uuidString }; let userid: String?; let fullname: String? }

struct NativeForumDiscussion: Decodable, Identifiable {
    var id: String { String(discussion ?? postid ?? name.hashValue) }
    let discussion: Int?
    let postid: Int?
    let name: String
    let subject: String?
    let message: String?

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        discussion = try? c.decode(Int.self, forKey: .discussion)
        postid = try? c.decode(Int.self, forKey: .postid)
        name = (try? c.decode(String.self, forKey: .name)) ?? (try? c.decode(String.self, forKey: .subject)) ?? "Discussion"
        subject = try? c.decode(String.self, forKey: .subject)
        message = try? c.decode(String.self, forKey: .message)
    }

    enum CodingKeys: String, CodingKey { case discussion, postid, name, subject, message }
}

struct NativeWikiSubwiki: Decodable, Identifiable { let id: Int; let canedit: Bool? }

struct NativeWikiPage: Decodable, Identifiable { var id: String { pageid.map(String.init) ?? title ?? UUID().uuidString }; let pageid: Int?; let title: String?; let content: String? }

struct NativeWorkshopPlanWrapper: Decodable { let userplan: NativeWorkshopUserPlan?; let warnings: [RawJSONValue]? }

struct NativeWorkshopUserPlan: Decodable { let phases: [String: NativeWorkshopPhase]? }

struct NativeWorkshopPhase: Decodable, Identifiable { var id: Int { code ?? title.hashValue }; let title: String; let active: Bool?; let code: Int?; let tasks: [String: NativeWorkshopTask]?; let actions: [String]? }

struct NativeWorkshopTask: Decodable, Identifiable { var id: String { code ?? title }; let title: String; let completed: String?; let details: String?; let code: String?; let link: String? }

struct NativeRealtimeQuizQuestion: Decodable, Identifiable { let id: String; let quizid: String?; let questionnum: String?; let questiontext: String?; let questiontime: String?; let image: String? }
