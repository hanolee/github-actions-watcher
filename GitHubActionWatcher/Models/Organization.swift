import Foundation

struct Organization: Codable, Identifiable, Hashable, Sendable {
    let id: Int
    let login: String
    let description: String?
    let avatarUrl: URL

    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }

    static func == (lhs: Organization, rhs: Organization) -> Bool {
        lhs.id == rhs.id
    }
}
