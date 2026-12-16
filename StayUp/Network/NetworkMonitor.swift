import Foundation
import Observation

enum NetworkPath: Equatable {
    case unknown
    case none
    case hotspot
    case primary
    case other

    var title: String {
        switch self {
        case .unknown: "Aguardando"
        case .none: "Sem rede"
        case .hotspot: "Hotspot"
        case .primary: "Rede principal"
        case .other: "Outra rede"
        }
    }

    var symbol: String {
        switch self {
        case .hotspot: "personalhotspot"
        case .none: "wifi.slash"
        default: "wifi"
        }
    }
}

@MainActor
@Observable
final class NetworkMonitor {
    private(set) var ssid: String?
    private(set) var path: NetworkPath = .unknown
    private(set) var internetUp: Bool?
    private(set) var failureCount = 0
    private(set) var statusLine = "Monitor desligado."
    private(set) var isRunning = false

    private var settings: SettingsStore?
    private var log: EventLog?
    private var notifications: SessionNotifications?
    private var loop: Task<Void, Never>?
    private var streak = FailureStreak(threshold: 3)
    private var ticking = false
    private var switchedByUs = false
    private var primarySeenAt: Date?
    private var nextAttemptAt: Date?
    private var backoffAttempt = 0
    private var notifiedMissingHotspot = false

    var isOnHotspot: Bool { path == .hotspot }

    func configure(settings: SettingsStore, log: EventLog, notifications: SessionNotifications) {
        self.settings = settings
        self.log = log
        self.notifications = notifications
        streak.threshold = settings.failureThreshold
    }

    func start() {
        guard loop == nil else { return }
        isRunning = true
        statusLine = "Verificando a internet."
        loop = Task { [weak self] in
            while !Task.isCancelled {
                await self?.tick()
                let seconds = self?.settings?.checkIntervalSeconds ?? 30
                try? await Task.sleep(for: .seconds(seconds))
            }
        }
    }

    func stop() {
        loop?.cancel()
        loop = nil
        isRunning = false
        statusLine = "Monitor desligado."
        internetUp = nil
        failureCount = 0
        streak.reset()
        nextAttemptAt = nil
        primarySeenAt = nil
    }

    func tick() async {
        if ticking { return }
        ticking = true
        defer { ticking = false }
        await performTick()
    }

    func connectHotspotNow() async {
        guard let hotspot = settings?.hotspotSSID, !hotspot.isEmpty else {
            statusLine = "Informe o nome do hotspot."
            return
        }
        await switchToHotspot(hotspot, manual: true)
    }

    private func performTick() async {
        guard let settings else { return }
        guard settings.hotspotEnabled else {
            statusLine = "Monitor desligado."
            return
        }
        let hotspot = settings.hotspotSSID
        guard !hotspot.isEmpty else {
            statusLine = "Informe o nome do hotspot."
            return
        }
        guard KeychainStore.hasPassword(service: StayUpIdentity.keychainHotspot, account: hotspot) else {
            statusLine = "Salve a senha do hotspot no Keychain."
            return
        }
        if let nextAttemptAt, Date() < nextAttemptAt {
            let seconds = max(1, Int(nextAttemptAt.timeIntervalSinceNow.rounded(.up)))
            statusLine = "Nova busca do hotspot em \(seconds) s."
            return
        }

        ssid = HotspotConnector.currentSSID()
        path = classify(ssid, primary: settings.primarySSID, hotspot: hotspot)
        if ssid == nil, !LocationAccess.shared.isAuthorized {
            statusLine = "O macOS esconde o nome da rede até você permitir a Localização."
        }

        let up = await InternetProbe().check()
        internetUp = up
        streak.threshold = settings.failureThreshold
        let tripped = streak.record(success: up)
        failureCount = streak.count

        if up {
            await handleSuccess(settings)
            return
        }

        primarySeenAt = nil
        statusLine = "Sem internet (\(failureCount)/\(settings.failureThreshold))."
        if failureCount == 1 {
            log?.record(.network, "A internet falhou.")
        }
        guard tripped else { return }
        guard path != .hotspot else {
            statusLine = "No hotspot, ainda sem internet."
            return
        }
        guard LocationAccess.shared.isAuthorized else {
            statusLine = "Sem internet. A Localização está desligada, então o scan não mostra o nome das redes."
            log?.record(.network, "Troca para o hotspot adiada: Localização desligada.")
            return
        }
        await switchToHotspot(hotspot, manual: false)
    }

    private func handleSuccess(_ settings: SettingsStore) async {
        nextAttemptAt = nil
        backoffAttempt = 0
        notifiedMissingHotspot = false
        if path == .hotspot, switchedByUs, settings.returnToPrimary, !settings.primarySSID.isEmpty {
            await considerReturn(settings)
            return
        }
        primarySeenAt = nil
        statusLine = path == .hotspot ? "No hotspot, com internet." : "Internet funcionando."
    }

    private func considerReturn(_ settings: SettingsStore) async {
        let primary = settings.primarySSID
        let visible = await HotspotConnector.isVisible(ssid: primary)
        guard visible else {
            primarySeenAt = nil
            statusLine = "No hotspot, com internet. A rede principal não apareceu."
            return
        }
        if primarySeenAt == nil {
            primarySeenAt = Date()
            log?.record(.network, "A rede principal \(primary) voltou a aparecer.")
        }
        let elapsed = Date().timeIntervalSince(primarySeenAt ?? Date())
        let needed = TimeInterval(settings.stableMinutes * 60)
        guard elapsed >= needed else {
            let minutesLeft = max(1, Int(((needed - elapsed) / 60).rounded(.up)))
            statusLine = "Rede principal vista. A volta espera cerca de \(minutesLeft) min de estabilidade."
            return
        }
        await returnToPrimary(settings)
    }

    private func returnToPrimary(_ settings: SettingsStore) async {
        let primary = settings.primarySSID
        log?.record(.network, "Tentando voltar para \(primary).")
        let password = try? KeychainStore.load(service: StayUpIdentity.keychainPrimary, account: primary)
        do {
            if let password, !password.isEmpty {
                try await HotspotConnector.connect(ssid: primary, password: password)
            } else {
                try await HotspotConnector.disassociate()
                try? await Task.sleep(for: .seconds(8))
            }
        } catch {
            log?.record(.network, "A volta para a rede principal falhou. Reconectando o hotspot.")
            await switchToHotspot(settings.hotspotSSID, manual: false)
            return
        }
        ssid = HotspotConnector.currentSSID()
        path = classify(ssid, primary: primary, hotspot: settings.hotspotSSID)
        let up = await InternetProbe().check()
        internetUp = up
        if path == .primary, up {
            switchedByUs = false
            primarySeenAt = nil
            statusLine = "De volta à rede principal."
            log?.record(.network, "Voltou para \(primary).")
            notifications?.post(title: "De volta à rede principal", body: primary)
            return
        }
        log?.record(.network, "A rede principal não ficou estável. Reconectando o hotspot.")
        await switchToHotspot(settings.hotspotSSID, manual: false)
    }

    private func switchToHotspot(_ hotspot: String, manual: Bool) async {
        let password: String
        do {
            password = try KeychainStore.load(service: StayUpIdentity.keychainHotspot, account: hotspot)
        } catch {
            statusLine = "Salve a senha do hotspot no Keychain."
            return
        }
        do {
            try await HotspotConnector.connect(ssid: hotspot, password: password)
            switchedByUs = true
            streak.reset()
            failureCount = 0
            backoffAttempt = 0
            nextAttemptAt = nil
            notifiedMissingHotspot = false
            ssid = HotspotConnector.currentSSID() ?? hotspot
            path = .hotspot
            statusLine = "Conectado ao hotspot \(hotspot)."
            log?.record(.network, manual ? "Conexão manual ao hotspot \(hotspot)." : "Internet caiu. Conectado ao hotspot \(hotspot).")
            notifications?.post(title: "Conectado ao hotspot", body: hotspot)
        } catch HotspotError.notFound {
            noteMissing(hotspot)
        } catch {
            backoffAttempt += 1
            let delay = Backoff.delay(attempt: backoffAttempt - 1)
            nextAttemptAt = Date().addingTimeInterval(delay)
            statusLine = "Não foi possível conectar no hotspot. Nova tentativa em \(Int(delay)) s."
            log?.record(.network, "Falha ao conectar no hotspot \(hotspot).")
        }
    }

    private func noteMissing(_ hotspot: String) {
        backoffAttempt += 1
        let delay = Backoff.delay(attempt: backoffAttempt - 1)
        nextAttemptAt = Date().addingTimeInterval(delay)
        statusLine = "O hotspot \(hotspot) não apareceu. Nova tentativa em \(Int(delay)) s."
        log?.record(.network, "O hotspot \(hotspot) não apareceu no scan.")
        guard !notifiedMissingHotspot else { return }
        notifiedMissingHotspot = true
        notifications?.post(
            title: "Hotspot não encontrado",
            body: "O StayUp não viu \(hotspot). Vai tentar de novo."
        )
    }

    private func classify(_ ssid: String?, primary: String, hotspot: String) -> NetworkPath {
        guard let ssid, !ssid.isEmpty else { return .none }
        if ssid == hotspot { return .hotspot }
        if !primary.isEmpty, ssid == primary { return .primary }
        return .other
    }
}
