import Foundation
import ObjectiveC
import Security

enum ClientAuthorization {
    /// Aceita só os binários StayUp e StayUpLoginCheck dentro deste mesmo .app,
    /// com a assinatura íntegra. Um processo qualquer do usuário não passa.
    static func authorize(_ connection: NSXPCConnection) -> Bool {
        guard let token = auditToken(of: connection) else {
            log("auditToken indisponível")
            return false
        }
        guard let code = code(for: token) else {
            log("sem SecCode para o cliente")
            return false
        }
        let validity = SecCodeCheckValidity(code, SecCSFlags(rawValue: 0), nil)
        guard validity == errSecSuccess else {
            log("assinatura do cliente recusada, status \(validity)")
            return false
        }
        guard let executable = executableURL(of: code) else {
            log("executável do cliente desconhecido")
            return false
        }
        let clientPath = executable.resolvingSymlinksInPath().standardizedFileURL.path
        let allowed = allowedExecutables()
        guard allowed.contains(clientPath) else {
            log("caminho recusado: \(clientPath)")
            return false
        }
        if let clientHash = leafHash(of: code), let ownHash = ownLeafHash(), clientHash != ownHash {
            log("certificado do cliente é diferente do helper")
            return false
        }
        return true
    }

    private static func allowedExecutables() -> Set<String> {
        let macos = appBundleURL().appendingPathComponent("Contents/MacOS", isDirectory: true)
        return [
            macos.appendingPathComponent(StayUpIdentity.appExecutable).resolvingSymlinksInPath().standardizedFileURL.path,
            macos.appendingPathComponent(StayUpIdentity.loginExecutable).resolvingSymlinksInPath().standardizedFileURL.path,
        ]
    }

    private static func appBundleURL() -> URL {
        let bundle = Bundle.main.bundleURL
        if bundle.pathExtension == "app" {
            return bundle
        }
        let executable = URL(fileURLWithPath: CommandLine.arguments[0]).resolvingSymlinksInPath()
        return executable
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
    }

    /// O SDK 27 não declara `auditToken` no header, mas o método segue em
    /// `NSXPCConnection`. O PID sozinho pode ser reaproveitado; o token não.
    private static func auditToken(of connection: NSXPCConnection) -> audit_token_t? {
        let selector = NSSelectorFromString("auditToken")
        guard let method = class_getInstanceMethod(NSXPCConnection.self, selector) else {
            return nil
        }
        typealias AuditTokenMethod = @convention(c) (AnyObject, Selector) -> audit_token_t
        let function = unsafeBitCast(method_getImplementation(method), to: AuditTokenMethod.self)
        return function(connection, selector)
    }

    private static func code(for token: audit_token_t) -> SecCode? {
        var token = token
        let data = withUnsafeBytes(of: &token) { Data($0) }
        let attributes = [kSecGuestAttributeAudit as String: data] as CFDictionary
        var code: SecCode?
        let status = SecCodeCopyGuestWithAttributes(nil, attributes, SecCSFlags(rawValue: 0), &code)
        guard status == errSecSuccess else {
            log("SecCodeCopyGuestWithAttributes status \(status)")
            return nil
        }
        return code
    }

    private static func executableURL(of code: SecCode) -> URL? {
        var staticCode: SecStaticCode?
        guard SecCodeCopyStaticCode(code, SecCSFlags(rawValue: 0), &staticCode) == errSecSuccess,
              let staticCode
        else { return nil }
        var info: CFDictionary?
        let flags = SecCSFlags(rawValue: kSecCSSigningInformation | kSecCSDynamicInformation)
        guard SecCodeCopySigningInformation(staticCode, flags, &info) == errSecSuccess,
              let info
        else { return nil }
        let dictionary = info as NSDictionary
        return dictionary[kSecCodeInfoMainExecutable as String] as? URL
    }

    private static func leafHash(of code: SecCode) -> Data? {
        var staticCode: SecStaticCode?
        guard SecCodeCopyStaticCode(code, SecCSFlags(rawValue: 0), &staticCode) == errSecSuccess,
              let staticCode
        else { return nil }
        return leafHash(of: staticCode)
    }

    private static func ownLeafHash() -> Data? {
        var code: SecCode?
        guard SecCodeCopySelf(SecCSFlags(rawValue: 0), &code) == errSecSuccess,
              let code
        else { return nil }
        return leafHash(of: code)
    }

    private static func leafHash(of staticCode: SecStaticCode) -> Data? {
        var info: CFDictionary?
        let flags = SecCSFlags(rawValue: kSecCSSigningInformation)
        guard SecCodeCopySigningInformation(staticCode, flags, &info) == errSecSuccess,
              let info
        else { return nil }
        let dictionary = info as NSDictionary
        guard let certificates = dictionary[kSecCodeInfoCertificates as String] as? [SecCertificate],
              let leaf = certificates.first
        else { return nil }
        return SecCertificateCopyData(leaf) as Data
    }

    private static func log(_ message: String) {
        fputs("StayUpHelper: \(message)\n", stderr)
    }
}
