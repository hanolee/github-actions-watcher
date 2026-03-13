import Foundation

struct OAuthToken: Codable, Sendable {
    let accessToken: String
    let tokenType: String
    let scope: String
}
