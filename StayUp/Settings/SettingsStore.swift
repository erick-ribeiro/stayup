import Foundation
import Observation

@MainActor
@Observable
final class SettingsStore {
    private let defaults: UserDefaults

    var defaultChoice: Int {
        didSet { store(defaultChoice, key: Keys.defaultChoice, allowed: { $0 == -1 || (1...DurationChoices.maximumMinutes).contains($0) }, fallback: 60) { defaultChoice = $0 } }
    }

    var closedLidEnabled: Bool {
        didSet { defaults.set(closedLidEnabled, forKey: Keys.closedLidEnabled) }
    }

    var onlyOnAC: Bool {
        didSet { defaults.set(onlyOnAC, forKey: Keys.onlyOnAC) }
    }

    var batteryFloor: Int {
        didSet { store(batteryFloor, key: Keys.batteryFloor, range: 5...50) { batteryFloor = $0 } }
    }

    var primarySSID: String {
        didSet { storeTrimmed(primarySSID, key: Keys.primarySSID) { primarySSID = $0 } }
    }

    var hotspotSSID: String {
        didSet { storeTrimmed(hotspotSSID, key: Keys.hotspotSSID) { hotspotSSID = $0 } }
    }

    var hotspotEnabled: Bool {
        didSet { defaults.set(hotspotEnabled, forKey: Keys.hotspotEnabled) }
    }

    var checkIntervalSeconds: Int {
        didSet { store(checkIntervalSeconds, key: Keys.checkIntervalSeconds, range: 15...300) { checkIntervalSeconds = $0 } }
    }

    var failureThreshold: Int {
        didSet { store(failureThreshold, key: Keys.failureThreshold, range: 1...10) { failureThreshold = $0 } }
    }

    var returnToPrimary: Bool {
        didSet { defaults.set(returnToPrimary, forKey: Keys.returnToPrimary) }
    }

    var stableMinutes: Int {
        didSet { store(stableMinutes, key: Keys.stableMinutes, range: 1...30) { stableMinutes = $0 } }
    }

    var heatAcknowledged: Bool {
        didSet { defaults.set(heatAcknowledged, forKey: Keys.heatAcknowledged) }
    }

    var didFinishOnboarding: Bool {
        didSet { defaults.set(didFinishOnboarding, forKey: Keys.didFinishOnboarding) }
    }

    init() {
        let defaults = UserDefaults(suiteName: StayUpIdentity.defaultsSuite) ?? .standard
        self.defaults = defaults
        defaultChoice = Self.allowed(defaults.object(forKey: Keys.defaultChoice) as? Int ?? 60, allowed: { $0 == -1 || (1...DurationChoices.maximumMinutes).contains($0) }, fallback: 60)
        closedLidEnabled = defaults.object(forKey: Keys.closedLidEnabled) as? Bool ?? true
        onlyOnAC = defaults.object(forKey: Keys.onlyOnAC) as? Bool ?? true
        batteryFloor = Self.clamped(defaults.object(forKey: Keys.batteryFloor) as? Int ?? 20, range: 5...50)
        primarySSID = defaults.string(forKey: Keys.primarySSID) ?? ""
        hotspotSSID = defaults.string(forKey: Keys.hotspotSSID) ?? ""
        hotspotEnabled = defaults.object(forKey: Keys.hotspotEnabled) as? Bool ?? false
        checkIntervalSeconds = Self.clamped(defaults.object(forKey: Keys.checkIntervalSeconds) as? Int ?? 30, range: 15...300)
        failureThreshold = Self.clamped(defaults.object(forKey: Keys.failureThreshold) as? Int ?? 3, range: 1...10)
        returnToPrimary = defaults.object(forKey: Keys.returnToPrimary) as? Bool ?? true
        stableMinutes = Self.clamped(defaults.object(forKey: Keys.stableMinutes) as? Int ?? 3, range: 1...30)
        heatAcknowledged = defaults.object(forKey: Keys.heatAcknowledged) as? Bool ?? false
        didFinishOnboarding = defaults.object(forKey: Keys.didFinishOnboarding) as? Bool ?? false
    }

    func reset() {
        defaults.removePersistentDomain(forName: StayUpIdentity.defaultsSuite)
    }

    private func store(_ value: Int, key: String, range: ClosedRange<Int>, correct: (Int) -> Void) {
        let clamped = Self.clamped(value, range: range)
        if clamped != value {
            correct(clamped)
            return
        }
        defaults.set(clamped, forKey: key)
    }

    private func store(_ value: Int, key: String, allowed: (Int) -> Bool, fallback: Int, correct: (Int) -> Void) {
        let resolved = Self.allowed(value, allowed: allowed, fallback: fallback)
        if resolved != value {
            correct(resolved)
            return
        }
        defaults.set(resolved, forKey: key)
    }

    private func storeTrimmed(_ value: String, key: String, correct: (String) -> Void) {
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed != value {
            correct(trimmed)
            return
        }
        defaults.set(trimmed, forKey: key)
    }

    private static func clamped(_ value: Int, range: ClosedRange<Int>) -> Int {
        min(max(value, range.lowerBound), range.upperBound)
    }

    private static func allowed(_ value: Int, allowed: (Int) -> Bool, fallback: Int) -> Int {
        allowed(value) ? value : fallback
    }

    private enum Keys {
        static let defaultChoice = "defaultChoice"
        static let closedLidEnabled = "closedLidEnabled"
        static let onlyOnAC = "onlyOnAC"
        static let batteryFloor = "batteryFloor"
        static let primarySSID = "primarySSID"
        static let hotspotSSID = "hotspotSSID"
        static let hotspotEnabled = "hotspotEnabled"
        static let checkIntervalSeconds = "checkIntervalSeconds"
        static let failureThreshold = "failureThreshold"
        static let returnToPrimary = "returnToPrimary"
        static let stableMinutes = "stableMinutes"
        static let heatAcknowledged = "heatAcknowledged"
        static let didFinishOnboarding = "didFinishOnboarding"
    }
}
