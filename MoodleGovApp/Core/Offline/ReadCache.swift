import Foundation
import CoreData
import Combine
import Network
import CryptoKit

struct CacheEnvelope: Codable {
    let cachedAt: Date
    let payload: Data
}

// MARK: - Read cache

/// Caches the *raw* decoded-but-not-yet-mapped wire payload for GET-style
/// (read) wsfunctions, keyed by function name + sorted params, so a retry
/// with identical params hits the same cache entry.
final class ReadCache {

    static let shared = ReadCache()
    private let store = OfflineFileStore.shared
    private init() {}

    static func key(wsfunction: String, params: [String: String]) -> String {
        let sortedParams = params.sorted(by: { $0.key < $1.key })
            .map { "\($0.key)=\($0.value)" }
            .joined(separator: "&")
        return "read::\(wsfunction)?\(sortedParams)"
    }

    func save(rawData: Data, wsfunction: String, params: [String: String]) {
        let envelope = CacheEnvelope(cachedAt: Date(), payload: rawData)
        guard let encoded = try? JSONEncoder().encode(envelope) else { return }
        store.write(encoded, for: Self.key(wsfunction: wsfunction, params: params))
    }

    /// Returns the cached raw payload and the time it was cached, if present.
    func load(wsfunction: String, params: [String: String]) -> (data: Data, cachedAt: Date)? {
        guard let raw = store.read(for: Self.key(wsfunction: wsfunction, params: params)),
              let envelope = try? JSONDecoder().decode(CacheEnvelope.self, from: raw) else { return nil }
        return (envelope.payload, envelope.cachedAt)
    }

    func clearAll() { store.clearAll() }
}
