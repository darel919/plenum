// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import AppKit
import QuartzCore

/// Spring movement and trackpad haptics shared by the popover controls.
@MainActor
enum Motion {
    static let stiffness: CGFloat = 320
    static let damping: CGFloat = 28

    /// Moves a layer to `point` with a spring. The layer ends at the new position even if
    /// the animation is skipped.
    static func spring(_ layer: CALayer, toPosition point: CGPoint) {
        let from = layer.presentation()?.position ?? layer.position
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        layer.position = point
        CATransaction.commit()
        guard from != point else { return }
        let animation = CASpringAnimation(keyPath: "position")
        animation.fromValue = NSValue(point: from)
        animation.toValue = NSValue(point: point)
        animation.stiffness = stiffness
        animation.damping = damping
        animation.duration = animation.settlingDuration
        layer.add(animation, forKey: "position")
    }

    static func detent() {
        NSHapticFeedbackManager.defaultPerformer.perform(.alignment, performanceTime: .default)
    }

    static func click() {
        NSHapticFeedbackManager.defaultPerformer.perform(.generic, performanceTime: .default)
    }
}
