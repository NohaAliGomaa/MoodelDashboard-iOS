// NetworkConfig.swift
// Single-tier configuration — talks to the real Moodle REST API only.
// No mock server, no environment switch. Base URL and webservice token
// are read from AppConfig.plist so nothing is hardcoded in source.
//
// AppConfig.plist keys:
//   "APIBaseURL"     → e.g. "https://moodle-test.itcorner.qzz.io"
//   "MOODLE_WS_TOKEN" → the persistent webservice token issued by the Moodle admin
//
// SECURITY NOTE: MOODLE_WS_TOKEN in AppConfig.plist is acceptable only because
// this is a fixed service-account token issued by Moodle admin for this app
// (not a per-user secret). It still must not be committed to a public repo —
// keep AppConfig.plist out of source control or inject it via your CI secrets
// store / Xcode build configuration for production builds.

import Foundation

enum NetworkConfig {

    static let moodleRestPath   = "/webservice/rest/server.php"
    static let moodleUploadPath = "/webservice/upload.php"

    static let connectTimeout: TimeInterval = 30
    static let readTimeout: TimeInterval    = 60

    private static func readAppConfig() -> [String: Any]? {
        guard
            let url   = Bundle.main.url(forResource: "AppConfig", withExtension: "plist"),
            let data  = try? Data(contentsOf: url),
            let plist = try? PropertyListSerialization.propertyList(
                from: data, options: [], format: nil) as? [String: Any]
        else { return nil }
        return plist
    }

    /// Real Moodle base URL, no trailing slash.
    static var baseURL: String {
        ((readAppConfig()?["APIBaseURL"] as? String) ?? (readAppConfig()?["MoodleBaseURL"] as? String) ?? "https://moodle-test.itcorner.qzz.io")
    }

    /// The persistent webservice token. Falls back to nil if not configured —
    /// callers must treat a missing token as a configuration error, not silently
    /// proceed with an empty string.
    static var webserviceToken: String? {
        (readAppConfig()?["MOODLE_WS_TOKEN"] as? String) ?? (readAppConfig()?["MoodleWSToken"] as? String)
    }

    /// Moodle user context id used by core_files_upload for profile photos / drafts.
    /// Add `UserContextID` to AppConfig.plist when the backend does not return usercontextid.
    static var userContextId: Int? {
        if let value = readAppConfig()?["UserContextID"] as? Int { return value }
        if let text = readAppConfig()?["UserContextID"] as? String { return Int(text) }
        return nil
    }
}
