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

    /// Fires `onVisible` once the visible part of the frame reaches `requiredVisibleRatio` of its height.
    /// Empty frames (not laid out yet) are ignored so the check runs again once the layout settles.
    /// - Parameter frame: The view frame in global coordinates.
    private func checkVisibility(frame: CGRect) {
        guard !hasTriggered, frame.height > 0 else { return }

        let screenHeight = UIScreen.main.bounds.height
        let visibleHeight = min(frame.maxY, screenHeight) - max(frame.minY, 0)

        if visibleHeight >= frame.height * requiredVisibleRatio {
            hasTriggered = true
            onVisible()
        }
    }
}
