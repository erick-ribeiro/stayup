import Foundation

final class HelperDelegate: NSObject, NSXPCListenerDelegate {
    private let lock = NSLock()
    private var connections: [ObjectIdentifier: NSXPCConnection] = [:]

    func listener(
        _ listener: NSXPCListener,
        shouldAcceptNewConnection newConnection: NSXPCConnection
    ) -> Bool {
        guard ClientAuthorization.authorize(newConnection) else {
            return false
        }
        let service = HelperService()
        newConnection.exportedInterface = NSXPCInterface(with: StayUpHelperXPC.self)
        newConnection.exportedObject = service
        let key = ObjectIdentifier(newConnection)
        newConnection.invalidationHandler = { [weak self, weak newConnection] in
            service.endFromInvalidation()
            guard let self, let newConnection else { return }
            self.remove(ObjectIdentifier(newConnection))
        }
        lock.lock()
        connections[key] = newConnection
        lock.unlock()
        newConnection.resume()
        return true
    }

    private func remove(_ key: ObjectIdentifier) {
        lock.lock()
        connections[key] = nil
        lock.unlock()
    }
}
