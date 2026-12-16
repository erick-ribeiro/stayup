import Foundation
import IOKit
import IOKit.pwr_mgt

struct SleepAssertionError: LocalizedError {
    var code: IOReturn

    var errorDescription: String? {
        "Não foi possível impedir o sono (IOKit \(code))."
    }
}

@MainActor
final class SleepAssertion {
    private var assertionID = IOPMAssertionID(0)
    private(set) var isHeld = false

    func acquire() throws {
        if isHeld { return }
        var id = IOPMAssertionID(0)
        let result = IOPMAssertionCreateWithName(
            kIOPMAssertionTypePreventSystemSleep as CFString,
            IOPMAssertionLevel(kIOPMAssertionLevelOn),
            "StayUp" as CFString,
            &id
        )
        guard result == kIOReturnSuccess else {
            throw SleepAssertionError(code: result)
        }
        assertionID = id
        isHeld = true
    }

    func release() {
        guard isHeld else { return }
        IOPMAssertionRelease(assertionID)
        assertionID = 0
        isHeld = false
    }
}
