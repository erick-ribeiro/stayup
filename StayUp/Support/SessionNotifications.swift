import Foundation
import UserNotifications

@MainActor
final class SessionNotifications: NSObject, UNUserNotificationCenterDelegate {
    private let center = UNUserNotificationCenter.current()
    private let warningID = "stayup.ending"

    func prepare() {
        center.delegate = self
        let extend = UNNotificationAction(identifier: "extend", title: "Estender 30 min", options: [])
        let stop = UNNotificationAction(identifier: "stop", title: "Desligar", options: [.destructive])
        let category = UNNotificationCategory(identifier: "sessionEnding", actions: [extend, stop], intentIdentifiers: [])
        center.setNotificationCategories([category])
    }

    func requestAuthorization() async -> Bool {
        do {
            return try await center.requestAuthorization(options: [.alert, .sound])
        } catch {
            return false
        }
    }

    func authorizationStatus() async -> UNAuthorizationStatus {
        await center.notificationSettings().authorizationStatus
    }

    func scheduleWarning(at end: Date) {
        let fireAfter = end.timeIntervalSinceNow - 5 * 60
        guard fireAfter > 1 else { return }
        let content = UNMutableNotificationContent()
        content.title = "O StayUp acaba em 5 minutos"
        content.body = "Você pode estender por mais 30 minutos."
        content.sound = .default
        content.categoryIdentifier = "sessionEnding"
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: fireAfter, repeats: false)
        center.add(UNNotificationRequest(identifier: warningID, content: content, trigger: trigger))
    }

    func cancelWarning() {
        center.removePendingNotificationRequests(withIdentifiers: [warningID])
    }

    func post(title: String, body: String) {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default
        center.add(UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: nil))
    }

    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        [.banner, .sound]
    }

    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse
    ) async {
        let action = response.actionIdentifier
        await MainActor.run {
            switch action {
            case "extend":
                AppModel.shared.power.extend()
            case "stop":
                AppModel.shared.power.stop(reason: "Você desligou pelo aviso.", origin: .user)
            default:
                break
            }
        }
    }
}
