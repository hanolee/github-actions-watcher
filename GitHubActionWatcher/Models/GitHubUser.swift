import Foundation

struct GitHubUser: Codable, Sendable {
    let login: String
    let id: Int
    let avatarUrl: URL
    let name: String?
}
