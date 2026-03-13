import Foundation

struct Repository: Codable, Identifiable, Sendable {
    let id: Int
    let name: String
    let fullName: String
    let isPrivate: Bool
    let htmlUrl: URL
    let owner: Owner

    enum CodingKeys: String, CodingKey {
        case id, name, fullName, htmlUrl, owner
        case isPrivate = "private"
    }

    struct Owner: Codable, Sendable {
        let login: String
    }
}
