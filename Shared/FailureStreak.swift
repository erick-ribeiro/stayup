import Foundation

struct FailureStreak {
    private(set) var count = 0
    var threshold: Int

    init(threshold: Int) {
        self.threshold = threshold
    }

    /// Devolve `true` quando as falhas seguidas atingem o limite.
    mutating func record(success: Bool) -> Bool {
        if success {
            count = 0
            return false
        }
        count += 1
        return count >= max(threshold, 1)
    }

    mutating func reset() {
        count = 0
    }
}
