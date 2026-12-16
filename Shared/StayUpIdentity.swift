import Foundation

enum StayUpIdentity {
    static let bundleID = "local.stayup"
    static let helperMachService = "local.stayup.helper"
    static let daemonPlist = "local.stayup.helper.plist"
    static let agentPlist = "local.stayup.logincheck.plist"
    static let appExecutable = "StayUp"
    static let loginExecutable = "StayUpLoginCheck"
    static let helperExecutable = "StayUpHelper"
    static let defaultsSuite = "local.stayup"
    static let keychainHotspot = "local.stayup.hotspot"
    static let keychainPrimary = "local.stayup.primary"
    static let probeURL = URL(string: "https://www.apple.com/library/test/success.html")!
}
