//
//  BarChartAnimator.swift
//  EchoLedger
//
//  Created by Julien Cotte on 25/06/2026.
//

import SwiftUI

/// Controls the progressive reveal of chart data points with a staggered animation.
/// Each item becomes visible sequentially after a configurable delay.
@Observable
final class BarChartAnimator {

    var visibleItems = 0

    private(set) var hasStarted = false
    private var task: Task<Void, Never>?

    /// Cancels any in-flight reveal, then reveals items one by one so each bar animates in after the previous one.
    /// The first item appears immediately; the following ones are spaced by `delay`.
    /// - Parameters:
    ///   - count: Total number of items to reveal.
    ///   - delay: Time between two consecutive reveals.
    func start(for count: Int, delay: Double = 0.1) {
        task?.cancel()

        hasStarted = true
        visibleItems = 0

        task = Task {
            for index in 0..<count {
                if index > 0 {
                    try? await Task.sleep(nanoseconds: UInt64(delay * 1_000_000_000))
                }

                guard !Task.isCancelled else { return }

                withAnimation(.easeOut(duration: 0.8)) {
                    visibleItems = index + 1
                }
            }
        }
    }
}
