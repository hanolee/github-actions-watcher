import Foundation
import Network

actor OAuthCallbackServer {
    private var listener: NWListener?
    private var continuation: CheckedContinuation<String, Error>?

    func start() async throws -> String {
        return try await withCheckedThrowingContinuation { continuation in
            self.continuation = continuation

            do {
                let params = NWParameters.tcp
                let listener = try NWListener(using: params, on: NWEndpoint.Port(rawValue: Constants.oauthCallbackPort)!)
                self.listener = listener

                listener.newConnectionHandler = { [weak self] connection in
                    Task { await self?.handleConnection(connection) }
                }

                listener.stateUpdateHandler = { state in
                    switch state {
                    case .failed(let error):
                        continuation.resume(throwing: error)
                    default:
                        break
                    }
                }

                listener.start(queue: .global())
            } catch {
                continuation.resume(throwing: error)
            }
        }
    }

    func stop() {
        listener?.cancel()
        listener = nil
    }

    private func handleConnection(_ connection: NWConnection) {
        connection.start(queue: .global())

        connection.receive(minimumIncompleteLength: 1, maximumLength: 65536) { [weak self] data, _, _, error in
            Task { await self?.processRequest(data: data, connection: connection, error: error) }
        }
    }

    private func processRequest(data: Data?, connection: NWConnection, error: NWError?) {
        guard let data = data, let request = String(data: data, encoding: .utf8) else {
            continuation?.resume(throwing: OAuthError.invalidCallback)
            return
        }

        // Parse GET /callback?code=xxx&state=xxx
        guard let urlString = request.split(separator: " ").dropFirst().first,
              let components = URLComponents(string: String(urlString)),
              let code = components.queryItems?.first(where: { $0.name == "code" })?.value else {
            sendResponse(connection: connection, body: "Error: Missing authorization code")
            continuation?.resume(throwing: OAuthError.missingCode)
            return
        }

        let html = """
        <html><body style="font-family: -apple-system, sans-serif; text-align: center; padding-top: 100px;">
        <h1>✅ Authentication Successful</h1>
        <p>You can close this tab and return to GitHub Action Watcher.</p>
        </body></html>
        """
        sendResponse(connection: connection, body: html)

        continuation?.resume(returning: code)
        continuation = nil
        stop()
    }

    private func sendResponse(connection: NWConnection, body: String) {
        let response = """
        HTTP/1.1 200 OK\r
        Content-Type: text/html\r
        Content-Length: \(body.utf8.count)\r
        Connection: close\r
        \r
        \(body)
        """
        let data = Data(response.utf8)
        connection.send(content: data, completion: .contentProcessed { _ in
            connection.cancel()
        })
    }
}

enum OAuthError: LocalizedError {
    case invalidCallback
    case missingCode
    case tokenExchangeFailed(String)
    case stateMismatch

    var errorDescription: String? {
        switch self {
        case .invalidCallback: return "Invalid OAuth callback"
        case .missingCode: return "Missing authorization code"
        case .tokenExchangeFailed(let reason): return "Token exchange failed: \(reason)"
        case .stateMismatch: return "OAuth state mismatch"
        }
    }
}
