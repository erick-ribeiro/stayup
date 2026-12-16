import Foundation

enum Backoff {
    static let steps: [TimeInterval] = [30, 60, 120, 300]

    static func delay(attempt: Int) -> TimeInterval {
        let index = min(max(0, attempt), steps.count - 1)
        return steps[index]
    }
}
