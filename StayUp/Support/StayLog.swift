import os

enum StayLog {
    static let power = Logger(subsystem: "local.stayup", category: "power")
    static let network = Logger(subsystem: "local.stayup", category: "network")
    static let system = Logger(subsystem: "local.stayup", category: "system")
}
