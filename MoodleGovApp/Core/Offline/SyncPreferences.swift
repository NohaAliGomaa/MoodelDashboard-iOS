//
//  SyncPreferences.swift
//  MoodleGovApp
//
// User-controlled preference for whether *automatic* syncing of queued
// writes (see WriteQueue in OfflineStore.swift) is restricted to Wi-Fi,
// or also allowed over a cellular/data connection.
//
// This mirrors the option called out in the Moodle app's offline docs:
// "Users can decide if they want to allow synchronisation only when
// connected to a Wi-Fi network or also when using a data network."
//
// Scope: this preference only gates AUTOMATIC sync (on reconnect, and on
// the periodic timer in AppSession) — not manual reads, which are always
// allowed over any connection, and not the read-cache fallback, which
// requires no connection at all. A user can still tap "Sync now anyway"
// in the offline banner to force a one-off sync over cellular even when
// this is enabled.
//
// Backed by UserDefaults (not the JSON OfflineStore) since it's a single
// small boolean, not request/response payload data.

import Foundation
import Combine

final class SyncPreferences: ObservableObject {

    static let shared = SyncPreferences()

    /// Shared so other code (e.g. AppSession reading the current value)
    /// and SwiftUI's @AppStorage, if ever used for the same setting,
    /// agree on where it lives.
    static let storageKey = "sync.syncOnWifiOnly"

    /// Default false: sync is allowed on both Wi-Fi and cellular unless
    /// the user explicitly opts into the stricter behavior.
    @Published var syncOnWifiOnly: Bool {
        didSet {
            UserDefaults.standard.set(syncOnWifiOnly, forKey: Self.storageKey)
        }
    }

    private init() {
        syncOnWifiOnly = UserDefaults.standard.bool(forKey: Self.storageKey)
    }
}
