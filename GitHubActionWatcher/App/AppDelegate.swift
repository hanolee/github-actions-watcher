import AppKit
import SwiftUI

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusItem: NSStatusItem?
    private var popover: NSPopover?

    let appState = AppState()
    var authService: AuthService!
    var gitHubService: GitHubService!
    var pollingService: WorkflowPollingService!
    var notificationService: NotificationService!

    func applicationDidFinishLaunching(_ notification: Notification) {
        setupServices()
        setupStatusItem()
        setupPopover()
        restoreSession()
    }

    private func setupServices() {
        let keychainManager = KeychainManager()
        authService = AuthService(keychainManager: keychainManager)
        let apiClient = GitHubAPIClient(keychainManager: keychainManager)
        gitHubService = GitHubService(apiClient: apiClient)
        notificationService = NotificationService()
        pollingService = WorkflowPollingService(
            appState: appState,
            gitHubService: gitHubService,
            notificationService: notificationService
        )

        notificationService.requestPermission()
    }

    private func setupStatusItem() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)

        if let button = statusItem?.button {
            button.image = NSImage(systemSymbolName: "questionmark.circle", accessibilityDescription: "GitHub Actions")
            button.action = #selector(togglePopover)
            button.target = self
        }

        // Observe state changes for icon updates
        Task { @MainActor in
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(1))
                updateStatusIcon()
            }
        }
    }

    private func setupPopover() {
        let popover = NSPopover()
        popover.contentSize = NSSize(width: 400, height: 500)
        popover.behavior = .transient
        popover.contentViewController = NSHostingController(
            rootView: StatusItemView(
                appState: appState,
                authService: authService,
                gitHubService: gitHubService,
                pollingService: pollingService
            )
        )
        self.popover = popover
    }

    @objc private func togglePopover() {
        guard let popover = popover, let button = statusItem?.button else { return }

        if popover.isShown {
            popover.performClose(nil)
        } else {
            popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
            NSApp.activate(ignoringOtherApps: true)
        }
    }

    private func updateStatusIcon() {
        let iconName = appState.aggregateStatus.iconName
        statusItem?.button?.image = NSImage(
            systemSymbolName: iconName,
            accessibilityDescription: "GitHub Actions Status"
        )
    }

    private func restoreSession() {
        Task {
            do {
                if let user = try await authService.restoreSession(gitHubService: gitHubService) {
                    await MainActor.run {
                        appState.currentUser = user
                        appState.isAuthenticated = true
                    }
                    try await loadOrganizations()
                    pollingService.startPolling()
                }
            } catch {
                print("Session restore failed: \(error)")
            }
        }
    }

    private func loadOrganizations() async throws {
        let orgs = try await gitHubService.fetchUserOrganizations()
        await MainActor.run {
            appState.availableOrganizations = orgs
            if appState.selectedOrganizations.isEmpty {
                appState.selectedOrganizations = orgs
            }
        }
    }
}
