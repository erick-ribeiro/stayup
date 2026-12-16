import XCTest

final class LogicTests: XCTestCase {
    func testOnlyTheTwoSleepCommandsAreAllowed() {
        XCTAssertEqual(PMSetCommand.arguments(disablesSleep: true), ["-a", "disablesleep", "1"])
        XCTAssertEqual(PMSetCommand.arguments(disablesSleep: false), ["-a", "disablesleep", "0"])
        XCTAssertEqual(PMSetCommand.executablePath, "/usr/bin/pmset")
        XCTAssertTrue(PMSetCommand.isAllowed(["-a", "disablesleep", "1"]))
        XCTAssertTrue(PMSetCommand.isAllowed(["-a", "disablesleep", "0"]))
        XCTAssertTrue(PMSetCommand.isAllowed(["-g"]))
        XCTAssertFalse(PMSetCommand.isAllowed(["-a", "disablesleep", "1; rm -rf /"]))
        XCTAssertFalse(PMSetCommand.isAllowed(["-a", "sleep", "0"]))
        XCTAssertFalse(PMSetCommand.isAllowed(["-a", "disablesleep", "1", "extra"]))
        XCTAssertFalse(PMSetCommand.isAllowed(["disablesleep", "1"]))
        XCTAssertFalse(PMSetCommand.isAllowed([]))
    }

    func testParsesSleepDisabledFlag() {
        let enabled = """
        System-wide power settings:
         SleepDisabled\t\t1
        """
        let disabled = """
        System-wide power settings:
         SleepDisabled\t\t0
         displaysleep\t\t10
        """
        XCTAssertTrue(PMSetOutput.sleepIsDisabled(enabled))
        XCTAssertFalse(PMSetOutput.sleepIsDisabled(disabled))
        XCTAssertFalse(PMSetOutput.sleepIsDisabled("nothing here"))
        XCTAssertFalse(PMSetOutput.sleepIsDisabled("SleepDisabled"))
    }

    func testFailureStreakResetsOnSuccess() {
        var streak = FailureStreak(threshold: 3)
        XCTAssertFalse(streak.record(success: false))
        XCTAssertFalse(streak.record(success: false))
        XCTAssertEqual(streak.count, 2)
        XCTAssertFalse(streak.record(success: true))
        XCTAssertEqual(streak.count, 0)
        XCTAssertFalse(streak.record(success: false))
        XCTAssertFalse(streak.record(success: false))
        XCTAssertTrue(streak.record(success: false))
        XCTAssertTrue(streak.record(success: false))
    }

    func testBackoffCapsAtFiveMinutes() {
        XCTAssertEqual(Backoff.delay(attempt: 0), 30)
        XCTAssertEqual(Backoff.delay(attempt: 1), 60)
        XCTAssertEqual(Backoff.delay(attempt: 2), 120)
        XCTAssertEqual(Backoff.delay(attempt: 3), 300)
        XCTAssertEqual(Backoff.delay(attempt: 9), 300)
        XCTAssertEqual(Backoff.delay(attempt: -1), 30)
    }

    func testTimeFormattingBoundaries() {
        XCTAssertEqual(TimeFormatting.compact(remaining: 0), "0s")
        XCTAssertEqual(TimeFormatting.compact(remaining: 59), "59s")
        XCTAssertEqual(TimeFormatting.compact(remaining: 60), "1min")
        XCTAssertEqual(TimeFormatting.compact(remaining: 3599), "59min")
        XCTAssertEqual(TimeFormatting.compact(remaining: 3600), "1h00")
        XCTAssertEqual(TimeFormatting.compact(remaining: 7500), "2h05")
        XCTAssertEqual(TimeFormatting.long(remaining: 0), "0 s")
        XCTAssertEqual(TimeFormatting.long(remaining: 125), "2 min")
        XCTAssertEqual(TimeFormatting.long(remaining: 7500), "2h 05min")
        XCTAssertEqual(TimeFormatting.spoken(remaining: 0), "0 segundos")
        XCTAssertEqual(TimeFormatting.spoken(remaining: 60), "1 minuto")
        XCTAssertEqual(TimeFormatting.spoken(remaining: 3660), "1 hora e 1 minuto")
        let end = Date(timeIntervalSince1970: 100)
        let now = Date(timeIntervalSince1970: 40)
        XCTAssertEqual(TimeFormatting.remainingSeconds(until: end, now: now), 60)
        XCTAssertEqual(TimeFormatting.remainingSeconds(until: now, now: end), 0)
    }

    func testDurationResolvePrefersCustomTime() {
        XCTAssertEqual(DurationChoices.resolve(customMinutes: 0, defaultChoice: 60), 60)
        XCTAssertNil(DurationChoices.resolve(customMinutes: 0, defaultChoice: -1))
        XCTAssertEqual(DurationChoices.resolve(customMinutes: 15, defaultChoice: 60), 15)
        XCTAssertEqual(DurationChoices.resolve(customMinutes: 24 * 60 + 30, defaultChoice: 60), 24 * 60)
        XCTAssertEqual(DurationChoices.all.map(\.minutes), [30, 60, 120, 240, 480, nil])
    }

    func testEventRecordHasNoPasswordField() throws {
        let event = StayEvent(
            id: UUID(uuidString: "AAAAAAAA-BBBB-CCCC-DDDD-EEEEEEEEEEEE")!,
            date: Date(timeIntervalSince1970: 0),
            kind: .network,
            message: "Conectado ao hotspot Casa"
        )
        let data = try JSONEncoder().encode(event)
        let object = try JSONSerialization.jsonObject(with: data) as? [String: Any]
        XCTAssertEqual(Set((object ?? [:]).keys), ["id", "date", "kind", "message"])
        let text = String(decoding: data, as: UTF8.self)
        XCTAssertFalse(text.contains("senha"))
        XCTAssertFalse(text.contains("password"))
    }
}
