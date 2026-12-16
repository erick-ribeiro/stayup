import AppKit
import Foundation

final class FinishBox: @unchecked Sendable {
    private let lock = NSLock()
    private let semaphore = DispatchSemaphore(value: 0)
    private var didFinish = false

    func finish(_ message: String) {
        lock.lock()
        let already = didFinish
        didFinish = true
        lock.unlock()
        guard !already else { return }
        fputs("StayUpLoginCheck: \(message)\n", stderr)
        semaphore.signal()
    }

    func wait() {
        _ = semaphore.wait(timeout: .now() + 5)
    }
}

let stayUpIsRunning = MainActor.assumeIsolated {
    NSWorkspace.shared.runningApplications.contains {
        $0.bundleIdentifier == StayUpIdentity.bundleID
    }
}

if stayUpIsRunning {
    fputs("StayUpLoginCheck: o app está aberto, a sessão fica com ele.\n", stderr)
    exit(0)
}

let box = FinishBox()
let connection = NSXPCConnection(
    machServiceName: StayUpIdentity.helperMachService,
    options: .privileged
)
connection.remoteObjectInterface = NSXPCInterface(with: StayUpHelperXPC.self)
connection.resume()

let proxy = connection.remoteObjectProxyWithErrorHandler { error in
    box.finish("helper indisponível (\(error.localizedDescription)).")
} as! StayUpHelperXPC

proxy.ensureSleepEnabled { ok, message in
    if ok {
        box.finish("disablesleep restaurado para 0.")
    } else if message.isEmpty {
        box.finish("não foi possível restaurar o sono.")
    } else {
        box.finish(message)
    }
}

box.wait()
connection.invalidate()
exit(0)
