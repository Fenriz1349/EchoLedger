//
//  VisibilityObserver.swift
//  EchoLedger
//
//  Created by Julien Cotte on 25/06/2026.
//

import SwiftUI

/// Triggers a callback once, when enough of the view is visible on screen.
/// Designed for ScrollView / List content to avoid early `onAppear` triggers.
struct VisibilityObserver: ViewModifier {

    /// Fraction of the view height that must be visible before the callback fires.
    var requiredVisibleRatio: CGFloat = 0.9

    /// Called once when the view is first visible.
    let onVisible: () -> Void
    @State private var hasTriggered = false

    /// Wraps content with a clear GeometryReader that checks visibility on appear and on every frame change.
    /// - Parameter content: The view to observe.
    /// - Returns: The content with an invisible background measuring its position.
    func body(content: Content) -> some View {
        content
            .background(
                GeometryReader { proxy in
                    Color.clear
                        .onAppear {
                            checkVisibility(frame: proxy.frame(in: .global))
                        }
                        .onChange(of: proxy.frame(in: .global)) { _, newFrame in
                            checkVisibility(frame: newFrame)
                        }
                }
            )
    }

    /// Fires `onVisible` once, as soon as the frame is considered visible.
    /// - Parameter frame: The view frame in global coordinates.
    private func checkVisibility(frame: CGRect) {
        guard !hasTriggered else { return }

        let isVisible = Self.isVisible(
            frame: frame,
            screenHeight: UIScreen.main.bounds.height,
            requiredRatio: requiredVisibleRatio
        )

        if isVisible {
            hasTriggered = true
            onVisible()
        }
    }

    /// Tells whether enough of a frame is inside the screen.
    /// Empty frames (not laid out yet) are never visible, so the check runs again once the layout settles.
    /// - Parameters:
    ///   - frame: The view frame in global coordinates.
    ///   - screenHeight: Height of the screen, in points.
    ///   - requiredRatio: Fraction of the frame height that must be inside the screen.
    /// - Returns: True if the visible part reaches `requiredRatio` of the frame height.
    static func isVisible(frame: CGRect, screenHeight: CGFloat, requiredRatio: CGFloat) -> Bool {
        guard frame.height > 0 else { return false }

        let visibleHeight = min(frame.maxY, screenHeight) - max(frame.minY, 0)
        return visibleHeight >= frame.height * requiredRatio
    }
}
