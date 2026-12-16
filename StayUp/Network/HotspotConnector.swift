import CoreWLAN
import Foundation

enum HotspotError: LocalizedError {
    case noInterface
    case missingPassword
    case notFound
    case failed

    var errorDescription: String? {
        switch self {
        case .noInterface:
            "Nenhuma interface Wi-Fi encontrada."
        case .missingPassword:
            "A senha desta rede não está no Keychain."
        case .notFound:
            "A rede não apareceu no scan."
        case .failed:
            "Não foi possível conectar na rede."
        }
    }
}

enum HotspotConnector {
    static func currentSSID() -> String? {
        CWWiFiClient.shared().interface()?.ssid()
    }

    static func isVisible(ssid: String) async -> Bool {
        let name = ssid
        return await Task.detached {
            ((try? Self.networks(named: name)) ?? []).isEmpty == false
        }.value
    }

    static func connect(ssid: String, password: String) async throws {
        let name = ssid
        let secret = password
        try await Task.detached {
            try Self.associate(ssid: name, password: secret)
        }.value
    }

    static func disassociate() async throws {
        try await Task.detached {
            guard let interface = CWWiFiClient.shared().interface() else {
                throw HotspotError.noInterface
            }
            try interface.disassociate()
        }.value
    }

    private static func associate(ssid: String, password: String) throws {
        let found = try networks(named: ssid)
        guard let network = found.first else { throw HotspotError.notFound }
        guard let interface = CWWiFiClient.shared().interface() else { throw HotspotError.noInterface }
        do {
            try interface.associate(to: network, password: password)
        } catch {
            throw HotspotError.failed
        }
    }

    private static func networks(named ssid: String) throws -> [CWNetwork] {
        guard let interface = CWWiFiClient.shared().interface() else { throw HotspotError.noInterface }
        return Array(try interface.scanForNetworks(withSSID: Data(ssid.utf8)))
    }
}
