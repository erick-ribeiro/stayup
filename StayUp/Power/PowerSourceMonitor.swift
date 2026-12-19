import Foundation
import IOKit
import IOKit.ps

struct PowerSnapshot: Equatable {
    var onAC: Bool
    var batteryPercent: Int?

    static let desktop = PowerSnapshot(onAC: true, batteryPercent: nil)

    var summary: String {
        if let batteryPercent {
            return onAC ? "Na tomada · \(batteryPercent)%" : "Na bateria · \(batteryPercent)%"
        }
        return "Sem bateria interna"
    }
}

enum PowerSourceReader {
    static func snapshot() -> PowerSnapshot {
        let adapterConnected = IOPSCopyExternalPowerAdapterDetails()?.takeRetainedValue() != nil
        guard let blob = IOPSCopyPowerSourcesInfo()?.takeRetainedValue() else {
            return PowerSnapshot(onAC: adapterConnected, batteryPercent: nil)
        }
        let providing = IOPSGetProvidingPowerSourceType(blob)?.takeUnretainedValue() as String?
        var onAC = adapterConnected || providing == (kIOPSACPowerValue as String)
        guard let list = IOPSCopyPowerSourcesList(blob)?.takeRetainedValue() as? [CFTypeRef] else {
            return PowerSnapshot(onAC: onAC, batteryPercent: nil)
        }
        for source in list {
            guard let raw = IOPSGetPowerSourceDescription(blob, source)?.takeUnretainedValue() else { continue }
            let description = raw as? [String: Any] ?? [:]
            let type = description[kIOPSTypeKey as String] as? String
            guard type == nil || type == (kIOPSInternalBatteryType as String) else { continue }
            guard description[kIOPSCurrentCapacityKey as String] != nil else { continue }
            let state = description[kIOPSPowerSourceStateKey as String] as? String
            let charging = (description[kIOPSIsChargingKey as String] as? NSNumber)?.boolValue ?? false
            if state == (kIOPSACPowerValue as String) || charging {
                onAC = true
            }
            return PowerSnapshot(onAC: onAC, batteryPercent: percent(in: description))
        }
        return PowerSnapshot(onAC: onAC, batteryPercent: nil)
    }

    private static func percent(in description: [String: Any]) -> Int? {
        let current = number(description[kIOPSCurrentCapacityKey as String])
        let max = number(description[kIOPSMaxCapacityKey as String])
        guard let current, let max, max > 0 else { return nil }
        return Int((current / max * 100).rounded())
    }

    private static func number(_ value: Any?) -> Double? {
        switch value {
        case let number as NSNumber: number.doubleValue
        case let double as Double: double
        case let int as Int: Double(int)
        default: nil
        }
    }
}

@MainActor
final class PowerSourceMonitor {
    var onChange: (() -> Void)?
    private var source: CFRunLoopSource?

    func start() {
        guard source == nil else { return }
        let context = Unmanaged.passUnretained(self).toOpaque()
        guard let created = IOPSNotificationCreateRunLoopSource({ context in
            guard let context else { return }
            let monitor = Unmanaged<PowerSourceMonitor>.fromOpaque(context).takeUnretainedValue()
            monitor.handle()
        }, context) else { return }
        let source = created.takeRetainedValue()
        self.source = source
        CFRunLoopAddSource(CFRunLoopGetMain(), source, .commonModes)
    }

    func stop() {
        if let source {
            CFRunLoopRemoveSource(CFRunLoopGetMain(), source, .commonModes)
        }
        source = nil
    }

    private nonisolated func handle() {
        Task { @MainActor in
            self.onChange?()
        }
    }
}
