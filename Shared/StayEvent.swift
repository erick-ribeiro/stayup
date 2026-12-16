import Foundation

enum StayEventKind: String, Codable {
    case power
    case network
    case system

    var title: String {
        switch self {
        case .power: "Energia"
        case .network: "Rede"
        case .system: "Sistema"
        }
    }
}

struct StayEvent: Codable, Identifiable, Equatable {
    var id: UUID
    var date: Date
    var kind: StayEventKind
    var message: String

    enum CodingKeys: String, CodingKey {
        case id
        case date
        case kind
        case message
    }
}
