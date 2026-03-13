import Foundation

struct GitHubEndpoint {
    let path: String
    let queryItems: [URLQueryItem]
    let method: String

    var url: URL {
        var components = URLComponents(string: Constants.githubAPIBaseURL)!
        components.path = path
        if !queryItems.isEmpty {
            components.queryItems = queryItems
        }
        return components.url!
    }

    // MARK: - User

    static var authenticatedUser: GitHubEndpoint {
        GitHubEndpoint(path: "/user", queryItems: [], method: "GET")
    }

    static var userOrganizations: GitHubEndpoint {
        GitHubEndpoint(
            path: "/user/orgs",
            queryItems: [URLQueryItem(name: "per_page", value: "100")],
            method: "GET"
        )
    }

    // MARK: - Organizations

    static func orgRepos(org: String, page: Int = 1) -> GitHubEndpoint {
        GitHubEndpoint(
            path: "/orgs/\(org)/repos",
            queryItems: [
                URLQueryItem(name: "type", value: "all"),
                URLQueryItem(name: "per_page", value: "100"),
                URLQueryItem(name: "page", value: "\(page)"),
                URLQueryItem(name: "sort", value: "pushed"),
                URLQueryItem(name: "direction", value: "desc"),
            ],
            method: "GET"
        )
    }

    // MARK: - Workflow Runs

    static func workflowRuns(
        owner: String,
        repo: String,
        actor: String? = nil,
        perPage: Int = 10
    ) -> GitHubEndpoint {
        var queryItems = [
            URLQueryItem(name: "per_page", value: "\(perPage)"),
        ]

        if let actor = actor {
            queryItems.append(URLQueryItem(name: "actor", value: actor))
        }

        return GitHubEndpoint(
            path: "/repos/\(owner)/\(repo)/actions/runs",
            queryItems: queryItems,
            method: "GET"
        )
    }
}
