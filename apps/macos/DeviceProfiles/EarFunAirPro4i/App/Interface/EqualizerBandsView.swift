// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import EarFunAirPro4i
import SwiftUI

/// Ten vertical sliders on the device's 21 steps, with the center step marking 0 dB.
struct EqualizerBandsView: View {
    let model: EqualizerModel

    var body: some View {
        HStack(spacing: 0) {
            ForEach(EqualizerCurve.bandsHz.indices, id: \.self) { band in
                VStack(spacing: 6) {
                    BandSlider(step: model.steps[band], stepCount: EqualizerModel.stepCount) {
                        model.setStep($0, forBand: band)
                    }
                    .accessibilityLabel("\(Self.label(for: EqualizerCurve.bandsHz[band])) Hz gain")
                    Text(Self.label(for: EqualizerCurve.bandsHz[band]))
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)
            }
        }
        .frame(height: 150)
    }

    private static func label(for hz: Double) -> String {
        hz >= 1000 ? "\(Int(hz / 1000))k" : "\(Int(hz))"
    }
}

private struct BandSlider: View {
    let step: Int
    let stepCount: Int
    let onChange: (Int) -> Void

    private let thumb: CGFloat = 18

    var body: some View {
        GeometryReader { proxy in
            let travel = proxy.size.height - thumb
            ZStack(alignment: .top) {
                Capsule().fill(.quaternary).frame(width: 4).frame(maxHeight: .infinity)
                Capsule()
                    .fill(Color.accentColor)
                    .frame(width: 4, height: abs(offset(step, travel) - offset(stepCount / 2, travel)))
                    .offset(y: min(offset(step, travel), offset(stepCount / 2, travel)) + thumb / 2)
                Circle()
                    .fill(.white)
                    .shadow(color: .black.opacity(0.25), radius: 2, y: 1)
                    .frame(width: thumb, height: thumb)
                    .offset(y: offset(step, travel))
            }
            .frame(maxWidth: .infinity)
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0).onChanged { drag in
                    let fraction = (drag.location.y - thumb / 2) / travel
                    onChange(Int((Double(stepCount - 1) * (1 - min(max(fraction, 0), 1))).rounded()))
                })
        }
        .accessibilityElement()
        .accessibilityValue("\(EqualizerCurve.gainPositionsDb[step], specifier: "%.0f") dB")
        .accessibilityAdjustableAction { direction in
            onChange(step + (direction == .increment ? 1 : -1))
        }
    }

    private func offset(_ step: Int, _ travel: CGFloat) -> CGFloat {
        travel * (1 - CGFloat(step) / CGFloat(stepCount - 1))
    }
}
