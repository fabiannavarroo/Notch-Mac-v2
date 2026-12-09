/*
 * Atoll (DynamicIsland)
 * Copyright (C) 2024-2026 Atoll Contributors
 *
 * This program is free software: you can redistribute it and/or modify
 * it under the terms of the GNU General Public License as published by
 * the Free Software Foundation, either version 3 of the License, or
 * (at your option) any later version.
 *
 * This program is distributed in the hope that it will be useful,
 * but WITHOUT ANY WARRANTY; without even the implied warranty of
 * MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See the
 * GNU General Public License for more details.
 *
 * You should have received a copy of the GNU General Public License
 * along with this program. If not, see <https://www.gnu.org/licenses/>.
 */

import XCTest

@testable import NotchMac

/// The media key tap cannot be created until Accessibility is granted, and
/// granting it does not relaunch the app — so the retry schedule is the only
/// thing standing between a denied prompt and volume keys that behave natively
/// for the rest of the session.
final class MediaKeyTapRetryPolicyTests: XCTestCase {
    private typealias Policy = MediaKeyTapRetryPolicy

    /// The common case: permission arrives seconds after the prompt.
    func testPollsFastEarlyOn() {
        XCTAssertEqual(Policy.interval(attempt: 1, elapsed: 2), Policy.fastInterval)
        XCTAssertEqual(Policy.interval(attempt: 5, elapsed: 10), Policy.fastInterval)
    }

    /// After the first minute, polling every two seconds is just burning
    /// wakeups for a user who has not opened System Settings.
    func testBacksOffAfterTheFastAttemptLimit() {
        let limit = Policy.fastAttemptLimit
        XCTAssertEqual(Policy.interval(attempt: limit - 1, elapsed: 58), Policy.fastInterval)
        XCTAssertEqual(Policy.interval(attempt: limit, elapsed: 60), Policy.slowInterval)
        XCTAssertEqual(Policy.interval(attempt: limit + 1, elapsed: 75), Policy.slowInterval)
    }

    /// Never give up: an ad-hoc signed update silently voids the Accessibility
    /// grant, and the user may only re-grant it hours later. Giving up left the
    /// native volume HUD drawing over the app's until relaunch.
    func testIdlesInsteadOfGivingUpAfterAnHour() {
        XCTAssertEqual(Policy.interval(attempt: 200, elapsed: Policy.idleAfter - 1), Policy.slowInterval)
        XCTAssertEqual(Policy.interval(attempt: 200, elapsed: Policy.idleAfter), Policy.idleInterval)
        XCTAssertEqual(Policy.interval(attempt: 10_000, elapsed: 86_400), Policy.idleInterval)
    }

    /// The idle cadence outranks the attempt count.
    func testIdleWinsOverFastPhase() {
        XCTAssertEqual(Policy.interval(attempt: 1, elapsed: Policy.idleAfter), Policy.idleInterval)
    }

    func testIntervalsGetSlowerInOrder() {
        XCTAssertGreaterThan(Policy.slowInterval, Policy.fastInterval)
        XCTAssertGreaterThan(Policy.idleInterval, Policy.slowInterval)
    }

    func testScheduleMatchesTheDocumentedValues() {
        XCTAssertEqual(Policy.fastInterval, 2)
        XCTAssertEqual(Policy.slowInterval, 15)
        XCTAssertEqual(Policy.idleInterval, 60)
        XCTAssertEqual(Policy.fastAttemptLimit, 30)
        XCTAssertEqual(Policy.idleAfter, 3600)
    }

    /// "Every 2s for the first minute" only holds while the interval and the
    /// attempt limit multiply out to 60s.
    func testFastPhaseCoversExactlyTheFirstMinute() {
        XCTAssertEqual(Policy.fastInterval * Double(Policy.fastAttemptLimit), 60)
    }
}
