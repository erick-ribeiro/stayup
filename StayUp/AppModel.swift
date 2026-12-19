import Observation

@MainActor
@Observable
final class AppModel {
    static let shared = AppModel()

    let settings = SettingsStore()
    let log = EventLog()
    let power = PowerManager()
    let network = NetworkMonitor()
    let notifications = SessionNotifications()
    var settingsTab = 0

    private var didStart = false

    private init() {
        power.configure(settings: settings, log: log, notifications: notifications)
        network.configure(settings: settings, log: log, notifications: notifications)
    }

    func start() {
        guard !didStart else { return }
        didStart = true
        notifications.prepare()
        if settings.hotspotEnabled {
            network.start()
        }
    }
}
