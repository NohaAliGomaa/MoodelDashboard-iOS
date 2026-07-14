import Foundation
import CoreData
import Combine
import Network
import CryptoKit

// MARK: - Write queue

/// A single pending write (e.g. an assignment submission, a preference
/// update, a notification-read flag) captured while offline so it can be
/// replayed in order once connectivity returns.
struct PendingWrite: Codable, Identifiable {
    let id: UUID
    let wsfunction: String
    let params: [String: String]
    let createdAt: Date
    /// Human-readable label for any "pending sync" UI, e.g. "Submit assignment".
    let label: String
}

/// Persists pending writes to disk (one file holding the whole ordered
/// queue, since queue size is small) and replays them via a supplied
/// executor when connectivity returns.
final class WriteQueue {

    static let shared = WriteQueue()

    private let container: NSPersistentContainer
    private let ioQueue = DispatchQueue(label: "com.gov.moodleapp.writequeue")

    private init(container: NSPersistentContainer = PersistenceController.shared.container) {
        self.container = container
    }

    /// Public, thread-safe snapshot of the current CoreData queue.
    var allItems: [PendingWrite] {
        ioQueue.sync { loadItems() }
    }

    @discardableResult
    func enqueue(wsfunction: String, params: [String: String], label: String) -> PendingWrite {
        let item = PendingWrite(
            id: UUID(),
            wsfunction: wsfunction,
            params: params,
            createdAt: Date(),
            label: label
        )

        ioQueue.sync {
            let context = container.newBackgroundContext()
            context.performAndWait {
                let object = NSEntityDescription.insertNewObject(
                    forEntityName: "PendingSyncAction",
                    into: context
                )
                object.setValue(item.id.uuidString, forKey: "id")
                object.setValue(item.wsfunction, forKey: "wsfunction")
                object.setValue(try? JSONEncoder().encode(item.params), forKey: "paramsData")
                object.setValue(item.createdAt, forKey: "createdAt")
                object.setValue(item.label, forKey: "label")
                object.setValue(item.createdAt.timeIntervalSince1970, forKey: "orderIndex")
                try? context.save()
            }
        }

        return item
    }

    func dequeue(_ id: UUID) {
        ioQueue.sync {
            let context = container.newBackgroundContext()
            context.performAndWait {
                let request = NSFetchRequest<NSManagedObject>(entityName: "PendingSyncAction")
                request.fetchLimit = 1
                request.predicate = NSPredicate(format: "id == %@", id.uuidString)
                if let object = try? context.fetch(request).first {
                    context.delete(object)
                    try? context.save()
                }
            }
        }
    }

    var pendingCount: Int {
        ioQueue.sync {
            let context = container.newBackgroundContext()
            var count = 0
            context.performAndWait {
                let request = NSFetchRequest<NSFetchRequestResult>(entityName: "PendingSyncAction")
                count = (try? context.count(for: request)) ?? 0
            }
            return count
        }
    }

    func clearAll() {
        ioQueue.sync {
            let context = container.newBackgroundContext()
            context.performAndWait {
                let request = NSFetchRequest<NSManagedObject>(entityName: "PendingSyncAction")
                if let objects = try? context.fetch(request) {
                    objects.forEach { context.delete($0) }
                }
                try? context.save()
            }
        }
    }

    /// Replays queued writes using `executor`, removing each item on
    /// success. Stops (for that item's *matching* subset only) at the first
    /// failure, so ordering/dependencies between writes of the same kind
    /// (e.g. save-then-submit) are preserved. Returns the number of items
    /// successfully flushed.
    ///
    /// - Parameter matching: when provided, only items for which this
    ///   returns `true` are considered; other items are left untouched
    ///   (not dequeued, not passed to `executor`). This lets more than one
    ///   independent queue consumer share the same on-disk queue without one
    ///   consumer's failure blocking another consumer's items, and without
    ///   accidentally dequeuing writes it doesn't know how to replay.
    @discardableResult
    func flush(matching: ((PendingWrite) -> Bool)? = nil, executor: @escaping (PendingWrite) async -> Bool) async -> Int {
        var flushed = 0
        for item in allItems {
            if let matching, !matching(item) { continue }
            let ok = await executor(item)
            if ok {
                dequeue(item.id)
                flushed += 1
            } else {
                break
            }
        }
        return flushed
    }

    private func loadItems() -> [PendingWrite] {
        let context = container.newBackgroundContext()
        var items: [PendingWrite] = []

        context.performAndWait {
            let request = NSFetchRequest<NSManagedObject>(entityName: "PendingSyncAction")
            request.sortDescriptors = [NSSortDescriptor(key: "orderIndex", ascending: true)]

            guard let objects = try? context.fetch(request) else { return }

            items = objects.compactMap { object in
                guard
                    let idString = object.value(forKey: "id") as? String,
                    let id = UUID(uuidString: idString),
                    let wsfunction = object.value(forKey: "wsfunction") as? String,
                    let paramsData = object.value(forKey: "paramsData") as? Data,
                    let params = try? JSONDecoder().decode([String: String].self, from: paramsData),
                    let createdAt = object.value(forKey: "createdAt") as? Date,
                    let label = object.value(forKey: "label") as? String
                else { return nil }

                return PendingWrite(
                    id: id,
                    wsfunction: wsfunction,
                    params: params,
                    createdAt: createdAt,
                    label: label
                )
            }
        }

        return items
    }
}
