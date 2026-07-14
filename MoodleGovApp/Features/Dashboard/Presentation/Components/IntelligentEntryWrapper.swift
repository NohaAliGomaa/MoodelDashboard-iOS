import SwiftUI

struct IntelligentEntryWrapper: Identifiable {
    let id: String; let rank: Int; let fullName: String; let xp: Int; let course: String?; let profileImageUrl: String?
    init(entry: LeaderboardEntry) {
        self.id             = "\(entry.id)"
        self.rank           = entry.rank
        self.fullName       = entry.name
        self.xp             = entry.score
        self.profileImageUrl = entry.avatarUrl
        self.course         = nil
    }
}
