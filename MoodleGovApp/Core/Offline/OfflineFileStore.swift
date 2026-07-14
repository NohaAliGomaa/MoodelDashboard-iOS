import Foundation
import CoreData
import Combine
import Network
import CryptoKit

// MARK: - CoreData-backed key/value store

/// CoreData-backed offline store used by ReadCache and WriteQueue.
/// The previous implementation used JSON files; this version stores the same
/// payloads in CoreData entities so the app has a real local database-backed
/// offline layer for cached API reads and queued writes.
final class OfflineFileStore {

    static let shared = OfflineFileStore()

    private let container: NSPersistentContainer
    private let ioQueue = DispatchQueue(label: "com.gov.moodleapp.coredata.offlinestore.io")

    private init(container: NSPersistentContainer = PersistenceController.shared.container) {
        self.container = container
    }

    func write(_ data: Data, for key: String) {
        ioQueue.sync {
            let context = container.newBackgroundContext()
            context.mergePolicy = NSMergeByPropertyObjectTrumpMergePolicy
            context.performAndWait {
                let object = fetchCacheObject(key: key, in: context)
                    ?? NSEntityDescription.insertNewObject(forEntityName: "OfflineCacheEntry", into: context)

                object.setValue(key.sha256Hex, forKey: "id")
                object.setValue(key, forKey: "cacheKey")
                object.setValue(Date(), forKey: "cachedAt")
                object.setValue(data, forKey: "payload")

                try? context.save()
            }
        }
    }

    func read(for key: String) -> Data? {
        ioQueue.sync {
            let context = container.newBackgroundContext()
            var result: Data?
            context.performAndWait {
                result = fetchCacheObject(key: key, in: context)?.value(forKey: "payload") as? Data
            }
            return result
        }
    }

    func delete(for key: String) {
        ioQueue.sync {
            let context = container.newBackgroundContext()
            context.performAndWait {
                if let object = fetchCacheObject(key: key, in: context) {
                    context.delete(object)
                    try? context.save()
                }
            }
        }
    }

    func clearAll() {
        ioQueue.sync {
            let context = container.newBackgroundContext()
            context.performAndWait {
                deleteAll(entityName: "OfflineCacheEntry", in: context)
                deleteAll(entityName: "PendingSyncAction", in: context)
                try? context.save()
            }
        }
    }

    private func fetchCacheObject(key: String, in context: NSManagedObjectContext) -> NSManagedObject? {
        let request = NSFetchRequest<NSManagedObject>(entityName: "OfflineCacheEntry")
        request.fetchLimit = 1
        request.predicate = NSPredicate(format: "id == %@", key.sha256Hex)
        return try? context.fetch(request).first
    }

    private func deleteAll(entityName: String, in context: NSManagedObjectContext) {
        let request = NSFetchRequest<NSManagedObject>(entityName: entityName)
        if let objects = try? context.fetch(request) {
            objects.forEach { context.delete($0) }
        }
    }
}
