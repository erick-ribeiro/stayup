import Foundation

enum PMSetError: LocalizedError {
    case refusedArguments
    case failed(String)

    var errorDescription: String? {
        switch self {
        case .refusedArguments:
            "O helper recusou argumentos fora da lista permitida."
        case .failed(let message):
            message.isEmpty ? "O pmset falhou." : message
        }
    }
}

enum PMSetRunner {
    static func apply(disablesSleep: Bool) throws {
        try run(PMSetCommand.arguments(disablesSleep: disablesSleep))
    }

    static func sleepIsDisabled() throws -> Bool {
        let output = try capture(PMSetCommand.readArguments)
        return PMSetOutput.sleepIsDisabled(output)
    }

    private static func run(_ arguments: [String]) throws {
        let (_, status) = try launch(arguments)
        if status != 0 {
            throw PMSetError.failed("pmset terminou com o código \(status).")
        }
    }

    private static func capture(_ arguments: [String]) throws -> String {
        let (data, status) = try launch(arguments)
        guard status == 0 else {
            throw PMSetError.failed("pmset -g terminou com o código \(status).")
        }
        return String(decoding: data, as: UTF8.self)
    }

    private static func launch(_ arguments: [String]) throws -> (Data, Int32) {
        guard PMSetCommand.isAllowed(arguments) else {
            throw PMSetError.refusedArguments
        }
        let process = Process()
        process.executableURL = URL(fileURLWithPath: PMSetCommand.executablePath)
        process.arguments = arguments
        let stdout = Pipe()
        let stderr = Pipe()
        process.standardOutput = stdout
        process.standardError = stderr
        try process.run()
        process.waitUntilExit()
        let output = stdout.fileHandleForReading.readDataToEndOfFile()
        let errorData = stderr.fileHandleForReading.readDataToEndOfFile()
        if process.terminationStatus != 0, output.isEmpty {
            let message = String(decoding: errorData, as: UTF8.self)
                .trimmingCharacters(in: .whitespacesAndNewlines)
            if !message.isEmpty {
                throw PMSetError.failed(message)
            }
        }
        return (output, process.terminationStatus)
    }
}
