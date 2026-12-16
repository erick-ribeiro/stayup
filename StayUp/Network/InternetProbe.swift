import Foundation

struct InternetProbe: Sendable {
    private struct Outcome {
        var accepted: Bool
        var needsGET: Bool
    }

    func check() async -> Bool {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.waitsForConnectivity = false
        configuration.timeoutIntervalForRequest = 5
        configuration.requestCachePolicy = .reloadIgnoringLocalAndRemoteCacheData
        let session = URLSession(configuration: configuration)
        let head = await request(session, method: "HEAD")
        if head.accepted { return true }
        guard head.needsGET else { return false }
        return await request(session, method: "GET").accepted
    }

    private func request(_ session: URLSession, method: String) async -> Outcome {
        var request = URLRequest(url: StayUpIdentity.probeURL)
        request.httpMethod = method
        request.timeoutInterval = 5
        request.cachePolicy = .reloadIgnoringLocalAndRemoteCacheData
        do {
            let (_, response) = try await session.data(for: request)
            guard let http = response as? HTTPURLResponse else {
                return Outcome(accepted: false, needsGET: false)
            }
            if let host = http.url?.host?.lowercased(), !host.hasSuffix("apple.com") {
                return Outcome(accepted: false, needsGET: false)
            }
            if (200...299).contains(http.statusCode) {
                return Outcome(accepted: true, needsGET: false)
            }
            if http.statusCode == 405 || http.statusCode == 501 {
                return Outcome(accepted: false, needsGET: true)
            }
            return Outcome(accepted: false, needsGET: false)
        } catch {
            return Outcome(accepted: false, needsGET: false)
        }
    }
}
