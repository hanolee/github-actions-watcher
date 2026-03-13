import AppKit
import UserNotifications

final class NotificationService: NSObject, UNUserNotificationCenterDelegate {

    override init() {
        super.init()
        UNUserNotificationCenter.current().delegate = self
    }

    func requestPermission() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { granted, error in
            if let error = error {
                print("Notification permission error: \(error)")
            }
        }
    }

    func sendWorkflowNotification(for run: WorkflowRun) {
        let content = UNMutableNotificationContent()

        if run.isSuccess {
            content.title = "✅ Workflow Succeeded"
        } else if run.isFailed {
            content.title = "❌ Workflow Failed"
        } else {
            content.title = "Workflow \(run.conclusion ?? run.status)"
        }

        content.body = "\(run.name) on \(run.repository.fullName) (\(run.headBranch))"
        content.sound = .default
        content.userInfo = ["htmlUrl": run.htmlUrl.absoluteString]

        let request = UNNotificationRequest(
            identifier: "workflow-\(run.id)",
            content: content,
            trigger: nil
        )

        UNUserNotificationCenter.current().add(request)
    }

    // MARK: - UNUserNotificationCenterDelegate

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping () -> Void
    ) {
        if let urlString = response.notification.request.content.userInfo["htmlUrl"] as? String,
           let url = URL(string: urlString) {
            NSWorkspace.shared.open(url)
        }
        completionHandler()
    }

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        completionHandler([.banner, .sound])
    }
}
