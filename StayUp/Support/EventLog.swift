import Foundation
import Observation

@MainActor
@Observable
final class EventLog {
    private(set) var events: [StayEvent] = []
    private let fileURL: URL
    private let limit = 500

    init() {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? URL(fileURLWithPath: NSTemporaryDirectory())
        let directory = base.appendingPathComponent("StayUp", isDirectory: true)
        fileURL = directory.appendingPathComponent("events.json")
        events = Self.load(from: fileURL)
    }

    func record(_ kind: StayEventKind, _ message: String) {
        let event = StayEvent(id: UUID(), date: Date(), kind: kind, message: message)
        events.insert(event, at: 0)
        if events.count > limit {
            events.removeLast(events.count - limit)
        }
        switch kind {
        case .power: StayLog.power.info("\(message, privacy: .public)")
        case .network: StayLog.network.info("\(message, privacy: .public)")
        case .system: StayLog.system.info("\(message, privacy: .public)")
        }
        persist()
    }

    func clear() {
        events = []
        try? FileManager.default.removeItem(at: fileURL)
    }

    private func persist() {
        let directory = fileURL.deletingLastPathComponent()
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        guard let data = try? encoder.encode(events) else { return }
        try? data.write(to: fileURL, options: .atomic)
    }

    private static func load(from url: URL) -> [StayEvent] {
        guard let data = try? Data(contentsOf: url) else { return [] }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return (try? decoder.decode([StayEvent].self, from: data)) ?? []
    }
}
