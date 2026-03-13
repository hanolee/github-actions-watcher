import SwiftUI

struct LoginView: View {
    let appState: AppState
    let authService: AuthService
    let gitHubService: GitHubService
    let pollingService: WorkflowPollingService

    @State private var isLoading = false
    @State private var errorMessage: String?

    var body: some View {
        VStack(spacing: 20) {
            Image(systemName: "checkmark.circle.badge.questionmark")
                .font(.system(size: 48))
                .foregroundColor(.accentColor)

            Text("GitHub Action Watcher")
                .font(.title2)
                .fontWeight(.bold)

            Text("Monitor your GitHub Actions workflow runs right from the menu bar.")
                .font(.caption)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)

            if let error = errorMessage {
                Text(error)
                    .font(.caption)
                    .foregroundColor(.red)
            }

            Button(action: signIn) {
                HStack {
                    if isLoading {
                        ProgressView()
                            .scaleEffect(0.7)
                    }
                    Image(systemName: "person.crop.circle.badge.checkmark")
                    Text("Sign in with GitHub")
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
            }
            .buttonStyle(.borderedProminent)
            .disabled(isLoading)
            .padding(.horizontal, 40)
        }
        .frame(width: 400, height: 300)
    }

    private func signIn() {
        isLoading = true
        errorMessage = nil

        Task {
            do {
                let token = try await authService.login()
                let user = try await gitHubService.fetchAuthenticatedUser()
                let orgs = try await gitHubService.fetchUserOrganizations()

                await MainActor.run {
                    appState.currentUser = user
                    appState.isAuthenticated = true
                    appState.availableOrganizations = orgs
                    appState.selectedOrganizations = orgs
                    isLoading = false
                }

                pollingService.startPolling()
            } catch {
                await MainActor.run {
                    errorMessage = error.localizedDescription
                    isLoading = false
                }
            }
        }
    }
}
