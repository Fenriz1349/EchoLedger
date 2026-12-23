//
//  VisibilityObserverTests.swift
//  EchoLedgerTests
//
//  Created by Julien Cotte on 23/12/2026.
//

import XCTest
@testable import EchoLedger

final class VisibilityObserverTests: XCTestCase {

    private let screenHeight: CGFloat = 800
    private let chartHeight: CGFloat = 200

    // MARK: Helpers

    /// Builds a frame of the standard chart height at the given vertical position.
    /// - Parameter minY: Top edge of the frame in global coordinates.
    /// - Returns: The frame.
    private func frame(minY: CGFloat) -> CGRect {
        CGRect(x: 0, y: minY, width: 300, height: chartHeight)
    }

    /// Runs the visibility check with the test screen height.
    /// - Parameters:
    ///   - frame: The frame to check.
    ///   - ratio: Fraction of the height that must be visible.
    /// - Returns: The result of the check.
    private func isVisible(_ frame: CGRect, ratio: CGFloat = 0.9) -> Bool {
        VisibilityObserver.isVisible(frame: frame, screenHeight: screenHeight, requiredRatio: ratio)
    }

    // MARK: Fully or mostly on screen

    /// Verifies that a frame fully inside the screen is visible.
    func test_isVisible_frameFullyOnScreen_isTrue() {
        XCTAssertTrue(isVisible(frame(minY: 300)))
    }

    /// Verifies that a frame exactly at the required ratio is visible.
    func test_isVisible_atRequiredRatio_isTrue() {
        // Bottom edge at 820: 20pt cut off, 180pt visible out of 200 = 90%.
        XCTAssertTrue(isVisible(frame(minY: 620)))
    }

    /// Verifies that a frame just under the required ratio is not visible.
    func test_isVisible_justUnderRequiredRatio_isFalse() {
        // Top edge at 621: 179pt visible out of 200, under 90%.
        XCTAssertFalse(isVisible(frame(minY: 621)))
    }

    // MARK: Partly on screen

    /// Verifies that a frame mostly below the screen is not visible.
    func test_isVisible_mostlyBelowScreen_isFalse() {
        XCTAssertFalse(isVisible(frame(minY: 750)))
    }

    /// Verifies that a frame mostly above the screen is not visible.
    func test_isVisible_mostlyAboveScreen_isFalse() {
        XCTAssertFalse(isVisible(frame(minY: -150)))
    }

    /// Verifies that a frame only a few points inside the screen is not visible — the early trigger of the first version.
    func test_isVisible_fewPointsOnScreen_isFalse() {
        XCTAssertFalse(isVisible(frame(minY: 798)))
    }

    // MARK: Fully off screen

    /// Verifies that a frame entirely below the screen is not visible.
    func test_isVisible_entirelyBelowScreen_isFalse() {
        XCTAssertFalse(isVisible(frame(minY: 1200)))
    }

    /// Verifies that a frame entirely above the screen is not visible.
    func test_isVisible_entirelyAboveScreen_isFalse() {
        XCTAssertFalse(isVisible(frame(minY: -500)))
    }

    // MARK: Not laid out yet

    /// Verifies that an empty frame is never visible, even at a position that would be on screen.
    func test_isVisible_emptyFrame_isFalse() {
        XCTAssertFalse(isVisible(CGRect(x: 0, y: 300, width: 300, height: 0)))
    }

    /// Verifies that a zero frame is not visible.
    func test_isVisible_zeroFrame_isFalse() {
        XCTAssertFalse(isVisible(.zero))
    }

    // MARK: Custom ratio

    /// Verifies that a lower ratio accepts a frame that a higher one rejects.
    func test_isVisible_lowerRatio_acceptsPartlyVisibleFrame() {
        let partlyVisible = frame(minY: 700)
        XCTAssertFalse(isVisible(partlyVisible, ratio: 0.9))
        XCTAssertTrue(isVisible(partlyVisible, ratio: 0.5))
    }
}
