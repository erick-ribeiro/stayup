import Foundation

enum PMSetOutput {
    /// Lê a linha `SleepDisabled` de `pmset -g`, com espaços ou tabulação.
    static func sleepIsDisabled(_ output: String) -> Bool {
        for raw in output.split(whereSeparator: \.isNewline) {
            let parts = raw.split { $0 == " " || $0 == "\t" }.map(String.init)
            if parts.count >= 2, parts[0] == "SleepDisabled" {
                return parts[1] == "1"
            }
        }
        return false
    }
}
