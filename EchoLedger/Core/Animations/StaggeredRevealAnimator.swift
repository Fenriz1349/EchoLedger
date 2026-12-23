//
//  StaggeredRevealAnimator.swift
//  EchoLedger
//
//  Created by Julien Cotte on 23/12/2026.
//

import SwiftUI

/// Reveals the items of a chart one after the other.
/// Charts compare an item's index to `visibleCount` to decide whether to draw it.
@Observable
final class StaggeredRevealAnimator {

    private(set) var visibleCount = 0
    private(set) var hasStarted = false

    private var task: Task<Void, Never>?

    /// Cancels any in-flight reveal and starts a new one from zero.
    /// The first item appears immediately, the following ones are spaced by `delay`.
    /// - Parameters:
    ///   - count: Number of items to reveal.
    ///   - delay: Time between two consecutive reveals.
    ///   - animation: The animation applied to each reveal.
    func start(for count: Int, delay: Double = 0.12, animation: Animation = .easeOut(duration: 0.6)) {
        task?.cancel()

        hasStarted = true
        visibleCount = 0

        task = Task {
            for index in 0..<count {
                if index > 0 {
                    try? await Task.sleep(nanoseconds: UInt64(delay * 1_000_000_000))
                }

                guard !Task.isCancelled else { return }

                withAnimation(animation) {
                    visibleCount = index + 1
                }
            }
        }
    }
}
