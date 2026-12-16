import Foundation

/// Únicos argumentos que o helper pode passar a `/usr/bin/pmset`.
/// Nada digitado na interface entra aqui.
enum PMSetCommand {
    static let executablePath = "/usr/bin/pmset"

    static func arguments(disablesSleep: Bool) -> [String] {
        ["-a", "disablesleep", disablesSleep ? "1" : "0"]
    }

    static let readArguments = ["-g"]

    static func isAllowed(_ arguments: [String]) -> Bool {
        arguments == Self.arguments(disablesSleep: true)
            || arguments == Self.arguments(disablesSleep: false)
            || arguments == readArguments
    }
}
