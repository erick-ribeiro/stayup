import Foundation

struct DurationChoice: Identifiable, Equatable {
    var minutes: Int?
    var title: String
    var id: Int { minutes ?? -1 }
}

enum DurationChoices {
    static let all: [DurationChoice] = [
        DurationChoice(minutes: 30, title: "30 min"),
        DurationChoice(minutes: 60, title: "1 h"),
        DurationChoice(minutes: 120, title: "2 h"),
        DurationChoice(minutes: 240, title: "4 h"),
        DurationChoice(minutes: 480, title: "8 h"),
        DurationChoice(minutes: nil, title: "Até eu desligar"),
    ]

    static let maximumMinutes = 24 * 60

    /// `nil` significa "até eu desligar".
    /// Minutos personalizados acima de zero têm prioridade sobre o padrão.
    static func resolve(customMinutes: Int, defaultChoice: Int) -> Int? {
        if customMinutes > 0 {
            return min(customMinutes, maximumMinutes)
        }
        if defaultChoice < 0 {
            return nil
        }
        return defaultChoice
    }
}
