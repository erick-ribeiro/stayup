import Foundation
import ServiceManagement

enum PrivilegedHelper {
    static var daemon: SMAppService { SMAppService.daemon(plistName: StayUpIdentity.daemonPlist) }
    static var agent: SMAppService { SMAppService.agent(plistName: StayUpIdentity.agentPlist) }
    static var mainApp: SMAppService { SMAppService.mainApp }

    static func registerBackgroundServices() throws {
        try register(daemon)
        try register(agent)
    }

    static func unregisterAll() {
        try? daemon.unregister()
        try? agent.unregister()
        try? mainApp.unregister()
    }

    static func openLoginItems() {
        SMAppService.openSystemSettingsLoginItems()
    }

    static func description(for status: SMAppService.Status) -> String {
        switch status {
        case .notRegistered:
            "O modo tampa fechada ainda não foi autorizado."
        case .enabled:
            "Serviço de fundo ativo. A tampa fechada pode permanecer acordada."
        case .requiresApproval:
            "Ative o StayUp em Ajustes do Sistema → Geral → Itens de Início."
        case .notFound:
            "O serviço não foi encontrado. Abra a cópia instalada em /Applications."
        @unknown default:
            "Estado desconhecido do serviço de fundo."
        }
    }

    private static func register(_ service: SMAppService) throws {
        do {
            try service.register()
        } catch let error as NSError where alreadyRegistered(error) {
            return
        }
    }

    private static func alreadyRegistered(_ error: NSError) -> Bool {
        error.domain == (kSMErrorDomain as String) && error.code == Int(kSMErrorAlreadyRegistered)
    }
}

enum HelperClientError: LocalizedError {
    case notConnected
    case failed(String)

    var errorDescription: String? {
        switch self {
        case .notConnected:
            "O serviço de fundo não respondeu."
        case .failed(let message):
            message.isEmpty ? "O serviço de fundo recusou o comando." : message
        }
    }
}

@MainActor
final class PrivilegedHelperClient {
    var onUnexpectedDisconnect: (() -> Void)?
    private var connection: NSXPCConnection?
    private var expectingInvalidation = false

    func beginSession(deadline: Date?) async throws {
        try await withCheckedThrowingContinuation { continuation in
            let box = ResumeBox<Void>()
            box.arm(continuation)
            let proxy = self.makeProxy(box)
            proxy.setSleepDisabled(true, deadline: deadline ?? Date(), hasDeadline: deadline != nil) { ok, message in
                if ok {
                    box.succeed()
                } else {
                    box.fail(HelperClientError.failed(message))
                }
            }
        }
    }

    func endSession() async {
        guard connection != nil else { return }
        expectingInvalidation = true
        await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
            let waiter = OnceSignal(continuation)
            guard let connection = self.connection else {
                waiter.signal()
                return
            }
            let proxy = connection.remoteObjectProxyWithErrorHandler { _ in
                waiter.signal()
            } as! StayUpHelperXPC
            proxy.setSleepDisabled(false, deadline: Date(), hasDeadline: false) { _, _ in
                waiter.signal()
            }
        }
        connection?.invalidate()
        connection = nil
    }

    func endSessionSync() {
        guard let connection else { return }
        expectingInvalidation = true
        let waiter = SemaphoreBox()
        let proxy = connection.remoteObjectProxy as! StayUpHelperXPC
        proxy.setSleepDisabled(false, deadline: Date(), hasDeadline: false) { _, _ in
            waiter.signal()
        }
        waiter.wait(1.5)
        connection.invalidate()
        self.connection = nil
    }

    func ensureSleepEnabled() async throws {
        let connection = NSXPCConnection(
            machServiceName: StayUpIdentity.helperMachService,
            options: .privileged
        )
        connection.remoteObjectInterface = NSXPCInterface(with: StayUpHelperXPC.self)
        connection.resume()
        defer { connection.invalidate() }
        try await withCheckedThrowingContinuation { continuation in
            let box = ResumeBox<Void>()
            box.arm(continuation)
            let proxy = connection.remoteObjectProxyWithErrorHandler { _ in
                box.fail(HelperClientError.notConnected)
            } as! StayUpHelperXPC
            proxy.ensureSleepEnabled { ok, message in
                if ok {
                    box.succeed()
                } else {
                    box.fail(HelperClientError.failed(message))
                }
            }
        }
    }

    func sleepIsDisabled() async throws -> Bool {
        try await withCheckedThrowingContinuation { continuation in
            let box = ResumeBox<Bool>()
            box.arm(continuation)
            let proxy = self.makeProxy(box)
            proxy.sleepIsDisabled { disabled, message in
                if message.isEmpty {
                    box.succeed(disabled)
                } else {
                    box.fail(HelperClientError.failed(message))
                }
            }
        }
    }

    private func makeProxy<Value: Sendable>(_ box: ResumeBox<Value>) -> StayUpHelperXPC {
        let connection = ensureConnection()
        return connection.remoteObjectProxyWithErrorHandler { _ in
            box.fail(HelperClientError.notConnected)
        } as! StayUpHelperXPC
    }

    private func ensureConnection() -> NSXPCConnection {
        if let connection { return connection }
        let connection = NSXPCConnection(
            machServiceName: StayUpIdentity.helperMachService,
            options: .privileged
        )
        connection.remoteObjectInterface = NSXPCInterface(with: StayUpHelperXPC.self)
        connection.invalidationHandler = { [weak self] in
            Task { @MainActor in
                self?.handleInvalidation()
            }
        }
        connection.resume()
        self.connection = connection
        return connection
    }

    private func handleInvalidation() {
        connection = nil
        if expectingInvalidation {
            expectingInvalidation = false
            return
        }
        onUnexpectedDisconnect?()
    }
}

final class OnceSignal: @unchecked Sendable {
    private let lock = NSLock()
    private var continuation: CheckedContinuation<Void, Never>?
    private var fired = false

    init(_ continuation: CheckedContinuation<Void, Never>) {
        self.continuation = continuation
    }

    func signal() {
        lock.lock()
        let current = continuation
        continuation = nil
        let already = fired
        fired = true
        lock.unlock()
        guard !already else { return }
        current?.resume()
    }
}

final class ResumeBox<Value: Sendable>: @unchecked Sendable {
    private let lock = NSLock()
    private var continuation: CheckedContinuation<Value, Error>?

    func arm(_ continuation: CheckedContinuation<Value, Error>) {
        lock.lock()
        self.continuation = continuation
        lock.unlock()
    }

    func succeed(_ value: Value) {
        take()?.resume(returning: value)
    }

    func fail(_ error: Error) {
        take()?.resume(throwing: error)
    }

    private func take() -> CheckedContinuation<Value, Error>? {
        lock.lock()
        defer { lock.unlock() }
        let current = continuation
        continuation = nil
        return current
    }
}

extension ResumeBox where Value == Void {
    func succeed() {
        succeed(())
    }
}

final class SemaphoreBox: @unchecked Sendable {
    private let semaphore = DispatchSemaphore(value: 0)

    func signal() {
        semaphore.signal()
    }

    func wait(_ seconds: Double) {
        _ = semaphore.wait(timeout: .now() + seconds)
    }
}
