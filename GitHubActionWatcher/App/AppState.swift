import Foundation
import Observation

enum AggregateStatus {
    case allPassing
    case someFailing
    case inProgress
    case unknown

    var iconName: String {
        switch self {
        case .allPassing: return "checkmark.circle.fill"
        case .someFailing: return "xmark.circle.fill"
        case .inProgress: return "arrow.triangle.2.circlepath.circle"
        case .unknown: return "questionmark.circle"
        }
    }

    var iconColor: String {
        switch self {
        case .allPassing: return "green"
        case .someFailing: return "red"
        case .inProgress: return "yellow"
        case .unknown: return "gray"
        }
    }
}

@Observable
final class AppState {
    var isAuthenticated = false
    var currentUser: GitHubUser?
    var workflowRuns: [WorkflowRun] = []
    var selectedOrganizations: [Organization] = []
    var availableOrganizations: [Organization] = []
    var pollingIntervalSeconds: Int = 30
    var lastUpdated: Date?
    var isLoading = false
    var errorMessage: String?

    var aggregateStatus: AggregateStatus {
        guard !workflowRuns.isEmpty else { return .unknown }

        let latestPerRepo = Dictionary(grouping: workflowRuns, by: { $0.repository.fullName })
            .compactMapValues { $0.sorted(by: { $0.createdAt > $1.createdAt }).first }

        let statuses = latestPerRepo.values

        if statuses.contains(where: { $0.status == "in_progress" || $0.status == "queued" }) {
            return .inProgress
        }
        if statuses.contains(where: { $0.conclusion == "failure" }) {
            return .someFailing
        }
        if statuses.allSatisfy({ $0.conclusion == "success" }) {
            return .allPassing
        }
        return .unknown
    }

    var myRuns: [WorkflowRun] {
        guard let login = currentUser?.login else { return workflowRuns }
        return workflowRuns.filter { $0.actor.login == login }
    }

    var groupedRuns: [(repoName: String, runs: [WorkflowRun])] {
        let grouped = Dictionary(grouping: myRuns, by: { $0.repository.fullName })
        return grouped
            .map { (repoName: $0.key, runs: $0.value.sorted(by: { $0.createdAt > $1.createdAt })) }
            .sorted(by: { $0.repoName < $1.repoName })
    }
}
