import Foundation
import Observation
import ServiceManagement

enum StopOrigin {
    case user
    case timer
    case battery
    case helper
    case quit
}

@MainActor
@Observable
final class PowerManager {
    private(set) var isActive = false
    private(set) var isIndefinite = false
    private(set) var endDate: Date?
    private(set) var power = PowerSnapshot.desktop
    private(set) var sleepDisabled = false
    private(set) var blockReason: String?
    private(set) var helperStatus: SMAppService.Status = .notRegistered
    private(set) var assertionHeld = false

    private let assertion = SleepAssertion()
    private let helper = PrivilegedHelperClient()
    private let sources = PowerSourceMonitor()
    private var settings: SettingsStore?
    private var log: EventLog?
    private var notifications: SessionNotifications?
    private var endTask: Task<Void, Never>?
    private var watchTask: Task<Void, Never>?
    private var sleepDisableHeld = false
    private var suddenTerminationDisabled = false
    private var generation = 0

    var helperDescription: String {
        PrivilegedHelper.description(for: helperStatus)
    }

    func configure(settings: SettingsStore, log: EventLog, notifications: SessionNotifications) {
        self.settings = settings
        self.log = log
        self.notifications = notifications
        helper.onUnexpectedDisconnect = { [weak self] in
            self?.helperDisconnected()
        }
        sources.onChange = { [weak self] in
            self?.refreshPower()
            self?.enforceBatteryPolicy()
        }
        sources.start()
        refreshPower()
        refreshHelperStatus()
        watchTask = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(10))
                guard let self else { return }
                self.refreshPower()
                self.enforceBatteryPolicy()
                await self.refreshSleepFlag()
            }
        }
    }

    func refreshPower() {
        power = PowerSourceReader.snapshot()
    }

    func refreshHelperStatus() {
        helperStatus = PrivilegedHelper.daemon.status
    }

    func registerHelper() {
        do {
            try PrivilegedHelper.registerBackgroundServices()
            refreshHelperStatus()
            log?.record(.system, "Serviço de fundo registrado.")
            if helperStatus != .enabled {
                PrivilegedHelper.openLoginItems()
            }
        } catch {
            blockReason = error.localizedDescription
            log?.record(.system, "Falha ao registrar o serviço de fundo.")
        }
    }

    func clearBlockReason() {
        blockReason = nil
    }

    func start(minutes: Int?) {
        blockReason = nil
        refreshPower()
        refreshHelperStatus()
        if let reason = policyBlock() {
            blockReason = reason
            return
        }
        let wantsClosedLid = settings?.closedLidEnabled ?? false
        if wantsClosedLid, settings?.heatAcknowledged != true {
            blockReason = "Confirme o aviso de calor antes de usar a tampa fechada."
            return
        }
        do {
            try assertion.acquire()
        } catch {
            blockReason = error.localizedDescription
            return
        }
        assertionHeld = true
        isActive = true
        isIndefinite = minutes == nil
        endDate = minutes.map { Date().addingTimeInterval(TimeInterval($0 * 60)) }
        generation += 1
        let token = generation
        scheduleEnd(token: token)
        if let endDate, let minutes, minutes > 5 {
            notifications?.scheduleWarning(at: endDate)
        } else {
            notifications?.cancelWarning()
        }
        let label = isIndefinite ? "até você desligar" : TimeFormatting.long(remaining: (minutes ?? 0) * 60)
        log?.record(.power, "Modo acordado ligado (\(label)).")

        guard wantsClosedLid else { return }
        guard helperStatus == .enabled else {
            blockReason = "A sessão vale com a tampa aberta. Para a tampa fechada, aprove o serviço em Itens de Início."
            return
        }
        let deadline = endDate?.addingTimeInterval(15)
        Task {
            do {
                try await helper.beginSession(deadline: deadline)
                guard generation == token, isActive else {
                    await helper.endSession()
                    return
                }
                sleepDisableHeld = true
                disableSudden()
                sleepDisabled = true
                log?.record(.power, "Tampa fechada protegida.")
            } catch {
                guard generation == token, isActive else { return }
                blockReason = "A sessão vale com a tampa aberta. A tampa fechada não foi armada: \(error.localizedDescription)"
                log?.record(.power, "Falha ao armar a tampa fechada.")
            }
        }
    }

    func stop(reason: String, origin: StopOrigin) {
        guard isActive || assertionHeld || sleepDisableHeld else { return }
        generation += 1
        endTask?.cancel()
        endTask = nil
        isActive = false
        isIndefinite = false
        endDate = nil
        assertion.release()
        assertionHeld = false
        notifications?.cancelWarning()
        let restore = sleepDisableHeld
        sleepDisableHeld = false
        enableSudden()
        if !reason.isEmpty {
            log?.record(.power, reason)
        }
        if restore {
            Task { await helper.endSession() }
        }
        switch origin {
        case .timer:
            notifications?.post(title: "O StayUp desligou", body: "O tempo acabou e o Mac já pode dormir.")
        case .battery, .helper:
            notifications?.post(title: "O StayUp desligou", body: reason)
        case .user, .quit:
            break
        }
    }

    func extend(by minutes: Int = 30) {
        guard isActive, !isIndefinite, var end = endDate else { return }
        end = end.addingTimeInterval(TimeInterval(minutes * 60))
        endDate = end
        generation += 1
        scheduleEnd(token: generation)
        notifications?.scheduleWarning(at: end)
        log?.record(.power, "Sessão estendida por \(minutes) min.")
        guard sleepDisableHeld else { return }
        let deadline = end.addingTimeInterval(15)
        Task { try? await helper.beginSession(deadline: deadline) }
    }

    func forceRestoreSleep() {
        stop(reason: "Você restaurou o sono.", origin: .user)
        Task {
            do {
                try await helper.ensureSleepEnabled()
                sleepDisabled = false
                log?.record(.power, "Sono do sistema restaurado.")
            } catch {
                blockReason = "Não consegui falar com o serviço. No Terminal: sudo /usr/bin/pmset -a disablesleep 0"
                log?.record(.power, "Falha ao restaurar o sono pelo serviço.")
            }
        }
    }

    func prepareToExit() {
        generation += 1
        endTask?.cancel()
        endTask = nil
        isActive = false
        isIndefinite = false
        endDate = nil
        assertion.release()
        assertionHeld = false
        notifications?.cancelWarning()
        if sleepDisableHeld {
            sleepDisableHeld = false
            enableSudden()
            helper.endSessionSync()
        }
    }

    func helperDisconnected() {
        guard isActive, sleepDisableHeld else { return }
        sleepDisableHeld = false
        enableSudden()
        stop(reason: "O serviço de fundo caiu. O sono do sistema foi restaurado.", origin: .helper)
    }

    func longRemaining(at date: Date) -> String {
        guard isActive else { return "Em espera" }
        if isIndefinite { return "Até você desligar" }
        guard let endDate else { return "Em espera" }
        return TimeFormatting.long(remaining: TimeFormatting.remainingSeconds(until: endDate, now: date))
    }

    func compactRemaining(at date: Date) -> String? {
        guard isActive else { return nil }
        if isIndefinite { return "∞" }
        guard let endDate else { return nil }
        return TimeFormatting.compact(remaining: TimeFormatting.remainingSeconds(until: endDate, now: date))
    }

    func spokenRemaining(at date: Date) -> String {
        guard isActive else { return "em espera" }
        if isIndefinite { return "até você desligar" }
        guard let endDate else { return "em espera" }
        return TimeFormatting.spoken(remaining: TimeFormatting.remainingSeconds(until: endDate, now: date))
    }

    var isEndingSoon: Bool {
        guard isActive, !isIndefinite, let endDate else { return false }
        let remaining = endDate.timeIntervalSinceNow
        return remaining > 0 && remaining <= 5 * 60
    }

    private func scheduleEnd(token: Int) {
        endTask?.cancel()
        guard let endDate else { return }
        let delay = max(0, endDate.timeIntervalSinceNow)
        endTask = Task {
            if delay > 0 {
                try? await Task.sleep(for: .seconds(delay))
            }
            guard !Task.isCancelled, generation == token else { return }
            stop(reason: "O tempo acabou.", origin: .timer)
        }
    }

    private func enforceBatteryPolicy() {
        guard isActive, let settings else { return }
        if settings.onlyOnAC && !power.onAC {
            let reason = "O StayUp desligou porque o Mac saiu da tomada."
            stop(reason: reason, origin: .battery)
            blockReason = reason
            return
        }
        if !power.onAC, let percent = power.batteryPercent, percent < settings.batteryFloor {
            let reason = "O StayUp desligou: bateria em \(percent)%, abaixo de \(settings.batteryFloor)%."
            stop(reason: reason, origin: .battery)
            blockReason = reason
        }
    }

    private func policyBlock() -> String? {
        guard let settings else { return nil }
        if settings.onlyOnAC && !power.onAC {
            return "O StayUp está configurado para funcionar só na tomada."
        }
        if !power.onAC, let percent = power.batteryPercent, percent < settings.batteryFloor {
            return "A bateria está em \(percent)%, abaixo do limite de \(settings.batteryFloor)%."
        }
        return nil
    }

    private func refreshSleepFlag() async {
        guard sleepDisableHeld else { return }
        if let value = try? await helper.sleepIsDisabled() {
            sleepDisabled = value
        }
    }

    private func disableSudden() {
        guard !suddenTerminationDisabled else { return }
        ProcessInfo.processInfo.disableSuddenTermination()
        suddenTerminationDisabled = true
    }

    private func enableSudden() {
        guard suddenTerminationDisabled else { return }
        ProcessInfo.processInfo.enableSuddenTermination()
        suddenTerminationDisabled = false
    }
}
