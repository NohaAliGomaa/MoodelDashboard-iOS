import Foundation

/// Identifies queue entries owned by the SCORM repository. The generic API
/// client receives only the inverse matcher and never needs SCORM knowledge.
enum ScormPendingWritePolicy {
    static func isScormWrite(_ item: PendingWrite) -> Bool {
        item.wsfunction.hasPrefix("scorm_")
    }

    static func isGeneralAPIWrite(_ item: PendingWrite) -> Bool {
        !isScormWrite(item)
    }
}
