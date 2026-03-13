import Foundation

final class GitHubAPIClient {
    private let keychainManager: KeychainManager
    private let session: URLSession
    private let decoder: JSONDecoder

    private(set) var rateLimitRemaining: Int = 5000
    private(set) var rateLimitReset: Date?

    init(keychainManager: KeychainManager, session: URLSession = .shared) {
        self.keychainManager = keychainManager
        self.session = session

        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        decoder.dateDecodingStrategy = .iso8601
        self.decoder = decoder
    }

    func request<T: Decodable>(_ endpoint: GitHubEndpoint) async throws -> T {
        var urlRequest = URLRequest(url: endpoint.url)
        urlRequest.httpMethod = endpoint.method

        // Auth header
        if let token = keychainManager.retrieve(forKey: Constants.keychainTokenKey) {
            urlRequest.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }

        urlRequest.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        urlRequest.setValue("2022-11-28", forHTTPHeaderField: "X-GitHub-Api-Version")

        let (data, response) = try await session.data(for: urlRequest)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw GitHubAPIError.invalidResponse
        }

        // Track rate limits
        if let remaining = httpResponse.value(forHTTPHeaderField: "X-RateLimit-Remaining"),
           let remainingInt = Int(remaining) {
            rateLimitRemaining = remainingInt
        }
        if let reset = httpResponse.value(forHTTPHeaderField: "X-RateLimit-Reset"),
           let resetTimestamp = TimeInterval(reset) {
            rateLimitReset = Date(timeIntervalSince1970: resetTimestamp)
        }

        switch httpResponse.statusCode {
        case 200...299:
            return try decoder.decode(T.self, from: data)
        case 401:
            throw GitHubAPIError.unauthorized
        case 403:
            throw GitHubAPIError.rateLimited(resetDate: rateLimitReset)
        case 404:
            throw GitHubAPIError.notFound
        default:
            throw GitHubAPIError.httpError(statusCode: httpResponse.statusCode)
        }
    }
}

enum GitHubAPIError: LocalizedError {
    case invalidResponse
    case unauthorized
    case rateLimited(resetDate: Date?)
    case notFound
    case httpError(statusCode: Int)

    var errorDescription: String? {
        switch self {
        case .invalidResponse: return "Invalid API response"
        case .unauthorized: return "Unauthorized. Please sign in again."
        case .rateLimited(let date):
            if let date = date {
                return "Rate limited. Resets at \(date.formatted(date: .omitted, time: .shortened))"
            }
            return "Rate limited. Please wait."
        case .notFound: return "Resource not found"
        case .httpError(let code): return "HTTP error \(code)"
        }
    }
}
