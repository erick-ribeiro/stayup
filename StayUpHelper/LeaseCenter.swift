import Foundation
import os

/// Dono do flag `disablesleep`. Toda chamada a `pmset` passa por esta fila.
final class LeaseCenter: @unchecked Sendable {
    static let shared = LeaseCenter()

    private let queue = DispatchQueue(label: "local.stayup.helper.leases")
    private let log = Logger(subsystem: "local.stayup", category: "helper")
    private var timers: [UUID: DispatchSourceTimer] = [:]
    private var leases: Set<UUID> = []

    func resetOnLaunch() {
        queue.sync {
            cancelAllTimersLocked()
            leases.removeAll()
            do {
                try applyLocked(false, reason: "início do daemon")
            } catch {
                log.error("falha ao restaurar o sono no início: \(error.localizedDescription, privacy: .public)")
            }
        }
    }

    func begin(id: UUID, deadline: Date?, completion: @escaping (Error?) -> Void) {
        queue.async {
            self.timers[id]?.cancel()
            self.timers[id] = nil
            self.leases.insert(id)
            do {
                try self.applyLocked(true, reason: "sessão ativa")
                if let deadline {
                    let timer = DispatchSource.makeTimerSource(queue: self.queue)
                    let delay = max(0, deadline.timeIntervalSinceNow)
                    timer.schedule(deadline: .now() + delay)
                    timer.setEventHandler { [weak self] in
                        guard let self else { return }
                        do {
                            try self.endLocked(id: id, reason: "prazo da sessão")
                        } catch {
                            self.log.error("falha ao encerrar a sessão no prazo: \(error.localizedDescription, privacy: .public)")
                        }
                    }
                    timer.resume()
                    self.timers[id] = timer
                }
                completion(nil)
            } catch {
                self.leases.remove(id)
                self.timers[id]?.cancel()
                self.timers[id] = nil
                completion(error)
            }
        }
    }

    func end(id: UUID, completion: @escaping (Error?) -> Void) {
        queue.async {
            do {
                try self.endLocked(id: id, reason: "fim da sessão")
                completion(nil)
            } catch {
                completion(error)
            }
        }
    }

    func ensureEnabled(completion: @escaping (Error?) -> Void) {
        queue.async {
            self.cancelAllTimersLocked()
            self.leases.removeAll()
            do {
                try self.applyLocked(false, reason: "restauração pedida")
                completion(nil)
            } catch {
                completion(error)
            }
        }
    }

    func readDisabled(completion: @escaping (Result<Bool, Error>) -> Void) {
        queue.async {
            do {
                completion(.success(try PMSetRunner.sleepIsDisabled()))
            } catch {
                completion(.failure(error))
            }
        }
    }

    private func endLocked(id: UUID, reason: String) throws {
        timers[id]?.cancel()
        timers[id] = nil
        leases.remove(id)
        if leases.isEmpty {
            try applyLocked(false, reason: reason)
        }
    }

    private func cancelAllTimersLocked() {
        for timer in timers.values {
            timer.cancel()
        }
        timers.removeAll()
    }

    private func applyLocked(_ disabled: Bool, reason: String) throws {
        do {
            try PMSetRunner.apply(disablesSleep: disabled)
            log.info("disablesleep \(disabled ? "1" : "0", privacy: .public) (\(reason, privacy: .public))")
        } catch {
            log.error("pmset falhou: \(error.localizedDescription, privacy: .public)")
            throw error
        }
    }
}
