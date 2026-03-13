import Foundation

final class WorkflowPollingService {
    private let appState: AppState
    private let gitHubService: GitHubService
    private let notificationService: NotificationService

    private var pollingTask: Task<Void, Never>?
    private var previousRunStates: [Int: String] = [:]  // runID -> status

    init(appState: AppState, gitHubService: GitHubService, notificationService: NotificationService) {
        self.appState = appState
        self.gitHubService = gitHubService
        self.notificationService = notificationService
    }

    func startPolling() {
        stopPolling()

        pollingTask = Task { [weak self] in
            guard let self else { return }

            // Initial fetch
            await self.poll()

            while !Task.isCancelled {
                let interval = await MainActor.run { self.appState.pollingIntervalSeconds }
                try? await Task.sleep(for: .seconds(interval))

                guard !Task.isCancelled else { break }
                await self.poll()
            }
        }
    }

    func stopPolling() {
        pollingTask?.cancel()
        pollingTask = nil
    }

    func pollNow() {
        Task { await poll() }
    }

    private func poll() async {
        await MainActor.run { appState.isLoading = true }

        do {
            let organizations = await MainActor.run { appState.selectedOrganizations }
            let actor = await MainActor.run { appState.currentUser?.login }

            let runs = try await gitHubService.fetchAllMonitoredRuns(
                organizations: organizations,
                actor: actor
            )

            // Detect status transitions for notifications
            let currentUser = await MainActor.run { appState.currentUser?.login }
            for run in runs {
                if let previousStatus = previousRunStates[run.id] {
                    if previousStatus != "completed" && run.status == "completed" {
                        // This run just completed
                        if run.actor.login == currentUser {
                            notificationService.sendWorkflowNotification(for: run)
                        }
                    }
                }
            }

            // Update tracked states
            previousRunStates = Dictionary(uniqueKeysWithValues: runs.map { ($0.id, $0.status) })

            await MainActor.run {
                appState.workflowRuns = runs
                appState.lastUpdated = Date()
                appState.isLoading = false
                appState.errorMessage = nil
            }
        } catch {
            await MainActor.run {
                appState.isLoading = false
                appState.errorMessage = error.localizedDescription
            }
        }
    }
}
