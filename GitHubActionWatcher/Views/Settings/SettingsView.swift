import SwiftUI

struct SettingsView: View {
    let appState: AppState
    let authService: AuthService
    let pollingService: WorkflowPollingService

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Settings")
                .font(.headline)

            // Organizations
            VStack(alignment: .leading, spacing: 8) {
                Text("Organizations")
                    .font(.subheadline)
                    .fontWeight(.medium)

                if appState.availableOrganizations.isEmpty {
                    Text("No organizations found")
                        .font(.caption)
                        .foregroundColor(.secondary)
                } else {
                    ForEach(appState.availableOrganizations) { org in
                        Toggle(isOn: Binding(
                            get: { appState.selectedOrganizations.contains(org) },
                            set: { isSelected in
                                if isSelected {
                                    appState.selectedOrganizations.append(org)
                                } else {
                                    appState.selectedOrganizations.removeAll { $0.id == org.id }
                                }
                                pollingService.startPolling()
                            }
                        )) {
                            HStack {
                                AsyncImage(url: org.avatarUrl) { image in
                                    image.resizable()
                                } placeholder: {
                                    Circle().fill(.gray.opacity(0.3))
                                }
                                .frame(width: 20, height: 20)
                                .clipShape(Circle())

                                Text(org.login)
                                    .font(.system(size: 13))
                            }
                        }
                        .toggleStyle(.checkbox)
                    }
                }
            }

            Divider()

            // Polling Interval
            VStack(alignment: .leading, spacing: 4) {
                Text("Polling Interval: \(appState.pollingIntervalSeconds)s")
                    .font(.subheadline)
                    .fontWeight(.medium)

                Slider(
                    value: Binding(
                        get: { Double(appState.pollingIntervalSeconds) },
                        set: { appState.pollingIntervalSeconds = Int($0) }
                    ),
                    in: 15...120,
                    step: 5
                )

                Text("Lower intervals use more API quota")
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }

            Divider()

            // Sign Out
            Button(action: signOut) {
                HStack {
                    Image(systemName: "rectangle.portrait.and.arrow.right")
                    Text("Sign Out")
                }
            }
            .buttonStyle(.plain)
            .foregroundColor(.red)
        }
        .padding(16)
        .frame(width: 300)
    }

    private func signOut() {
        pollingService.stopPolling()
        authService.logout()
        appState.isAuthenticated = false
        appState.currentUser = nil
        appState.workflowRuns = []
        appState.selectedOrganizations = []
        dismiss()
    }
}
