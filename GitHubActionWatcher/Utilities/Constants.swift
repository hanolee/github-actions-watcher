import Foundation

enum Constants {
    static let githubAPIBaseURL = "https://api.github.com"
    static let githubOAuthAuthorizeURL = "https://github.com/login/oauth/authorize"
    static let githubOAuthTokenURL = "https://github.com/login/oauth/access_token"

    // Register your OAuth App at: https://github.com/settings/developers
    // Set the callback URL to: http://localhost:19876/callback
    static let oauthClientID = "YOUR_CLIENT_ID"
    static let oauthClientSecret = "YOUR_CLIENT_SECRET"
    static let oauthRedirectURI = "http://localhost:19876/callback"
    static let oauthCallbackPort: UInt16 = 19876
    static let oauthScopes = "repo read:org"

    static let keychainServiceName = "com.githubactionwatcher.oauth"
    static let keychainTokenKey = "access_token"

    static let defaultPollingInterval = 30
    static let maxConcurrentAPIRequests = 5
}
