//
//  StaggeredRevealAnimatorTests.swift
//  EchoLedgerTests
//
//  Created by Julien Cotte on 23/12/2026.
//

import XCTest
@testable import EchoLedger

@MainActor
final class StaggeredRevealAnimatorTests: XCTestCase {

    private let shortDelay = 0.01

    // MARK: Helpers

    /// Polls until the condition holds or the timeout expires.
    /// - Parameters:
    ///   - timeout: Maximum time to wait, in seconds.
    ///   - condition: The condition to wait for.
    /// - Returns: True if the condition became true before the timeout.
    private func waitUntil(timeout: Double = 2, _ condition: () -> Bool) async -> Bool {
        let deadline = Date().addingTimeInterval(timeout)
        while Date() < deadline {
            if condition() { return true }
            try? await Task.sleep(nanoseconds: 5_000_000)
        }
        return condition()
    }

    // MARK: Initial state

    /// Verifies that a new animator has revealed nothing and has not started.
    func test_init_startsEmpty() {
        let animator = StaggeredRevealAnimator()
        XCTAssertEqual(animator.visibleCount, 0)
        XCTAssertFalse(animator.hasStarted)
    }

    // MARK: start

    /// Verifies that starting marks the animator as started without revealing anything synchronously.
    func test_start_setsHasStartedAndKeepsCountAtZero() {
        let animator = StaggeredRevealAnimator()
        animator.start(for: 3, delay: shortDelay)
        XCTAssertTrue(animator.hasStarted)
        XCTAssertEqual(animator.visibleCount, 0)
    }

    /// Verifies that every item ends up revealed.
    func test_start_revealsAllItems() async {
        let animator = StaggeredRevealAnimator()
        animator.start(for: 4, delay: shortDelay)
        let completed = await waitUntil { animator.visibleCount == 4 }
        XCTAssertTrue(completed)
    }

    /// Verifies that the count never goes past the number of items.
    func test_start_neverExceedsItemCount() async {
        let animator = StaggeredRevealAnimator()
        animator.start(for: 2, delay: shortDelay)
        _ = await waitUntil { animator.visibleCount == 2 }
        try? await Task.sleep(nanoseconds: 50_000_000)
        XCTAssertEqual(animator.visibleCount, 2)
    }

    /// Verifies that starting with no items reveals nothing.
    func test_start_withZeroItems_staysAtZero() async {
        let animator = StaggeredRevealAnimator()
        animator.start(for: 0, delay: shortDelay)
        try? await Task.sleep(nanoseconds: 50_000_000)
        XCTAssertEqual(animator.visibleCount, 0)
        XCTAssertTrue(animator.hasStarted)
    }

    /// Verifies that restarting a finished reveal goes back to zero immediately.
    func test_start_afterCompletion_resetsCountToZero() async {
        let animator = StaggeredRevealAnimator()
        animator.start(for: 3, delay: shortDelay)
        _ = await waitUntil { animator.visibleCount == 3 }

        animator.start(for: 3, delay: shortDelay)
        XCTAssertEqual(animator.visibleCount, 0)
    }

    /// Verifies that a restart cancels the previous reveal so it cannot push the count past the new total.
    func test_start_whileRevealing_cancelsPreviousReveal() async {
        let animator = StaggeredRevealAnimator()
        animator.start(for: 50, delay: 0.05)
        animator.start(for: 2, delay: shortDelay)

        _ = await waitUntil { animator.visibleCount == 2 }
        try? await Task.sleep(nanoseconds: 150_000_000)
        XCTAssertEqual(animator.visibleCount, 2)
    }
}
