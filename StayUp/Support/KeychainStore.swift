import Foundation
import Security

enum KeychainError: LocalizedError {
    case empty
    case missing
    case status(OSStatus)

    var errorDescription: String? {
        switch self {
        case .empty:
            "Informe o nome da rede e a senha."
        case .missing:
            "Não há senha desta rede no Keychain."
        case .status:
            "Não foi possível gravar a senha no Keychain."
        }
    }
}

enum KeychainStore {
    static func save(service: String, account: String, password: String) throws {
        let account = account.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !account.isEmpty, !password.isEmpty else { throw KeychainError.empty }
        let base = query(service: service, account: account)
        SecItemDelete(base as CFDictionary)
        var add = base
        add[kSecValueData as String] = Data(password.utf8)
        add[kSecAttrAccessible as String] = kSecAttrAccessibleWhenUnlockedThisDeviceOnly
        add[kSecAttrSynchronizable as String] = false
        let status = SecItemAdd(add as CFDictionary, nil)
        guard status == errSecSuccess else { throw KeychainError.status(status) }
    }

    static func load(service: String, account: String) throws -> String {
        let account = account.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !account.isEmpty else { throw KeychainError.missing }
        var query = query(service: service, account: account)
        query[kSecReturnData as String] = true
        query[kSecMatchLimit as String] = kSecMatchLimitOne
        var item: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &item)
        guard status == errSecSuccess, let data = item as? Data, let password = String(data: data, encoding: .utf8) else {
            throw status == errSecItemNotFound ? KeychainError.missing : KeychainError.status(status)
        }
        return password
    }

    static func hasPassword(service: String, account: String) -> Bool {
        let account = account.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !account.isEmpty else { return false }
        var query = query(service: service, account: account)
        query[kSecReturnAttributes as String] = true
        query[kSecReturnData as String] = false
        query[kSecMatchLimit as String] = kSecMatchLimitOne
        return SecItemCopyMatching(query as CFDictionary, nil) == errSecSuccess
    }

    static func delete(service: String, account: String) {
        let account = account.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !account.isEmpty else { return }
        SecItemDelete(query(service: service, account: account) as CFDictionary)
    }

    static func deleteAll() {
        SecItemDelete([
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: StayUpIdentity.keychainHotspot,
        ] as CFDictionary)
        SecItemDelete([
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: StayUpIdentity.keychainPrimary,
        ] as CFDictionary)
    }

    private static func query(service: String, account: String) -> [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
        ]
    }
}
