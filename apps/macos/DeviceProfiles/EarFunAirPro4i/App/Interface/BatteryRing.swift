// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import SwiftUI

/// One battery reading as a ring with the percentage inside and a caption below.
struct BatteryRing: View {
    let caption: String
    let percent: Int?
    var diameter: CGFloat = 64

    private var fraction: Double { Double(min(max(percent ?? 0, 0), 100)) / 100 }
    private var tint: Color { (percent ?? 100) <= 20 ? .red : .green }

    var body: some View {
        VStack(spacing: 6) {
            ZStack {
                Circle().stroke(.quaternary, lineWidth: 5)
                Circle()
                    .trim(from: 0, to: fraction)
                    .stroke(tint, style: StrokeStyle(lineWidth: 5, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .animation(.smooth, value: fraction)
                Text(percent.map { "\($0)%" } ?? "—")
                    .font(.system(size: diameter * 0.26, weight: .semibold).monospacedDigit())
            }
            .frame(width: diameter, height: diameter)
            Text(caption).font(.caption).foregroundStyle(.secondary)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(caption)
        .accessibilityValue(percent.map { "\($0) percent" } ?? "Unknown")
    }
}
