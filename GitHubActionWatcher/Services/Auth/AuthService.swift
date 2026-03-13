import AppKit
import Foundation

final class AuthService {
    private let keychainManager: KeychainManager
    private let callbackServer = OAuthCallbackServer()

    init(keychainManager: KeychainManager) {
        self.keychainManager = keychainManager
    }

    func login() async throws -> OAuthToken {
        // 1. Generate random state
        let state = UUID().uuidString

        // 2. Build authorization URL
        var components = URLComponents(string: Constants.githubOAuthAuthorizeURL)!
        components.queryItems = [
            URLQueryItem(name: "client_id", value: Constants.oauthClientID),
            URLQueryItem(name: "redirect_uri", value: Constants.oauthRedirectURI),
            URLQueryItem(name: "scope", value: Constants.oauthScopes),
            URLQueryItem(name: "state", value: state),
        ]

        guard let authURL = components.url else {
            throw OAuthError.invalidCallback
        }

        // 3. Start callback server and open browser concurrently
        async let codeTask = callbackServer.start()
        NSWorkspace.shared.open(authURL)

        // 4. Wait for authorization code
        let code = try await codeTask

        // 5. Exchange code for token
        let token = try await exchangeCodeForToken(code: code)

        // 6. Save token to Keychain
        try keychainManager.save(token: token.accessToken, forKey: Constants.keychainTokenKey)

        return token
    }

    func logout() {
        keychainManager.delete(forKey: Constants.keychainTokenKey)
    }

    func restoreSession(gitHubService: GitHubService) async throws -> GitHubUser? {
        guard keychainManager.retrieve(forKey: Constants.keychainTokenKey) != nil else {
            return nil
        }
        return try await gitHubService.fetchAuthenticatedUser()
    }

    private func exchangeCodeForToken(code: String) async throws -> OAuthToken {
        var request = URLRequest(url: URL(string: Constants.githubOAuthTokenURL)!)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        let body: [String: String] = [
            "client_id": Constants.oauthClientID,
            "client_secret": Constants.oauthClientSecret,
            "code": code,
            "redirect_uri": Constants.oauthRedirectURI,
        ]
        request.httpBody = try JSONEncoder().encode(body)

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 else {
            throw OAuthError.tokenExchangeFailed("HTTP error")
        }

        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        let token = try decoder.decode(OAuthToken.self, from: data)

        guard !token.accessToken.isEmpty else {
            throw OAuthError.tokenExchangeFailed("Empty access token")
        }

        return token
    }
}
