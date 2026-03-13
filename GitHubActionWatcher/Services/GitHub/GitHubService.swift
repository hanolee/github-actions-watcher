import Foundation

final class GitHubService {
    let apiClient: GitHubAPIClient

    init(apiClient: GitHubAPIClient) {
        self.apiClient = apiClient
    }

    func fetchAuthenticatedUser() async throws -> GitHubUser {
        try await apiClient.request(.authenticatedUser)
    }

    func fetchUserOrganizations() async throws -> [Organization] {
        try await apiClient.request(.userOrganizations)
    }

    func fetchOrgRepos(org: String) async throws -> [Repository] {
        try await apiClient.request(.orgRepos(org: org))
    }

    func fetchWorkflowRuns(owner: String, repo: String, actor: String? = nil) async throws -> [WorkflowRun] {
        let response: WorkflowRunsResponse = try await apiClient.request(
            .workflowRuns(owner: owner, repo: repo, actor: actor, perPage: 5)
        )
        return response.workflowRuns
    }

    func fetchAllMonitoredRuns(organizations: [Organization], actor: String?) async throws -> [WorkflowRun] {
        var allRuns: [WorkflowRun] = []

        for org in organizations {
            let repos = try await fetchOrgRepos(org: org.login)

            // Fetch runs concurrently with a limit
            let runs = try await withThrowingTaskGroup(of: [WorkflowRun].self) { group in
                var results: [WorkflowRun] = []
                var activeCount = 0

                for repo in repos {
                    if activeCount >= Constants.maxConcurrentAPIRequests {
                        if let partial = try await group.next() {
                            results.append(contentsOf: partial)
                            activeCount -= 1
                        }
                    }

                    group.addTask {
                        do {
                            return try await self.fetchWorkflowRuns(
                                owner: org.login,
                                repo: repo.name,
                                actor: actor
                            )
                        } catch {
                            // Skip repos where we can't fetch runs (e.g., no workflows)
                            return []
                        }
                    }
                    activeCount += 1
                }

                for try await partial in group {
                    results.append(contentsOf: partial)
                }

                return results
            }

            allRuns.append(contentsOf: runs)
        }

        return allRuns.sorted(by: { $0.createdAt > $1.createdAt })
    }
}
