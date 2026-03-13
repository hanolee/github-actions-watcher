import SwiftUI

struct StatusItemView: View {
    let appState: AppState
    let authService: AuthService
    let gitHubService: GitHubService
    let pollingService: WorkflowPollingService

    @State private var showSettings = false

    var body: some View {
        VStack(spacing: 0) {
            if !appState.isAuthenticated {
                LoginView(appState: appState, authService: authService, gitHubService: gitHubService, pollingService: pollingService)
            } else {
                headerView
                Divider()

                if appState.workflowRuns.isEmpty && !appState.isLoading {
                    emptyStateView
                } else {
                    runListView
                }

                Divider()
                footerView
            }
        }
        .frame(width: 400)
    }

    // MARK: - Header

    private var headerView: some View {
        HStack {
            if let user = appState.currentUser {
                AsyncImage(url: user.avatarUrl) { image in
                    image.resizable()
                } placeholder: {
                    Circle().fill(.gray.opacity(0.3))
                }
                .frame(width: 24, height: 24)
                .clipShape(Circle())

                Text(user.login)
                    .font(.headline)
                    .lineLimit(1)
            }

            Spacer()

            Button(action: { showSettings.toggle() }) {
                Image(systemName: "gear")
                    .font(.system(size: 14))
            }
            .buttonStyle(.plain)
            .popover(isPresented: $showSettings) {
                SettingsView(
                    appState: appState,
                    authService: authService,
                    pollingService: pollingService
                )
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
    }

    // MARK: - Run List

    private var runListView: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 0) {
                ForEach(appState.groupedRuns, id: \.repoName) { group in
                    sectionHeader(group.repoName)

                    ForEach(group.runs) { run in
                        WorkflowRunRow(run: run)
                        if run.id != group.runs.last?.id {
                            Divider().padding(.leading, 40)
                        }
                    }
                }
            }
        }
        .frame(maxHeight: 400)
    }

    private func sectionHeader(_ name: String) -> some View {
        Text(name)
            .font(.caption)
            .fontWeight(.semibold)
            .foregroundColor(.secondary)
            .padding(.horizontal, 16)
            .padding(.top, 10)
            .padding(.bottom, 4)
    }

    // MARK: - Empty State

    private var emptyStateView: some View {
        VStack(spacing: 8) {
            Image(systemName: "tray")
                .font(.system(size: 32))
                .foregroundColor(.secondary)
            Text("No workflow runs found")
                .font(.subheadline)
                .foregroundColor(.secondary)
            Text("Make sure you have selected organizations in settings.")
                .font(.caption)
                .foregroundColor(.tertiary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 40)
    }

    // MARK: - Footer

    private var footerView: some View {
        HStack {
            if let lastUpdated = appState.lastUpdated {
                Text("Updated \(lastUpdated.relativeString)")
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }

            if appState.isLoading {
                ProgressView()
                    .scaleEffect(0.6)
            }

            Spacer()

            Button(action: { pollingService.pollNow() }) {
                Image(systemName: "arrow.clockwise")
                    .font(.system(size: 12))
            }
            .buttonStyle(.plain)
            .disabled(appState.isLoading)

            Button("Quit") {
                NSApplication.shared.terminate(nil)
            }
            .buttonStyle(.plain)
            .font(.caption)
            .foregroundColor(.secondary)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
    }
}
