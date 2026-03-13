import Foundation

struct WorkflowRun: Codable, Identifiable, Sendable {
    let id: Int
    let name: String
    let status: String          // "queued", "in_progress", "completed"
    let conclusion: String?     // "success", "failure", "cancelled", "skipped", "timed_out"
    let headBranch: String
    let headSha: String
    let event: String           // "push", "pull_request", "schedule"
    let htmlUrl: URL
    let createdAt: Date
    let updatedAt: Date
    let actor: Actor
    let repository: RepositorySummary

    struct Actor: Codable, Sendable {
        let login: String
        let avatarUrl: URL
    }

    struct RepositorySummary: Codable, Sendable {
        let fullName: String
    }

    var isCompleted: Bool { status == "completed" }
    var isSuccess: Bool { conclusion == "success" }
    var isFailed: Bool { conclusion == "failure" }
    var isInProgress: Bool { status == "in_progress" || status == "queued" }
}

struct WorkflowRunsResponse: Codable, Sendable {
    let totalCount: Int
    let workflowRuns: [WorkflowRun]
}
