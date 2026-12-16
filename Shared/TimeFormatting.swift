import Foundation

enum TimeFormatting {
    static func remainingSeconds(until end: Date, now: Date) -> Int {
        max(0, Int(end.timeIntervalSince(now).rounded(.down)))
    }

    static func compact(remaining seconds: Int) -> String {
        let seconds = max(0, seconds)
        let hours = seconds / 3600
        let minutes = (seconds % 3600) / 60
        if hours > 0 {
            return String(format: "%dh%02d", hours, minutes)
        }
        if minutes > 0 {
            return "\(minutes)min"
        }
        return "\(seconds)s"
    }

    static func long(remaining seconds: Int) -> String {
        let seconds = max(0, seconds)
        let hours = seconds / 3600
        let minutes = (seconds % 3600) / 60
        let secs = seconds % 60
        if hours > 0 {
            return String(format: "%dh %02dmin", hours, minutes)
        }
        if minutes > 0 {
            return "\(minutes) min"
        }
        return "\(secs) s"
    }

    static func spoken(remaining seconds: Int) -> String {
        let seconds = max(0, seconds)
        let hours = seconds / 3600
        let minutes = (seconds % 3600) / 60
        let secs = seconds % 60
        var parts: [String] = []
        if hours == 1 {
            parts.append("1 hora")
        } else if hours > 1 {
            parts.append("\(hours) horas")
        }
        if minutes == 1 {
            parts.append("1 minuto")
        } else if minutes > 1 {
            parts.append("\(minutes) minutos")
        }
        if parts.isEmpty {
            if secs == 1 {
                parts.append("1 segundo")
            } else {
                parts.append("\(secs) segundos")
            }
        }
        return parts.joined(separator: " e ")
    }
}
