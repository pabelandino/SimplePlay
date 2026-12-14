//
//  PanKnobView.swift
//  LvoqPlayback
//

import SwiftUI

struct PanKnobView: View {
    @Binding var pan: Double

    private let trackHeight: CGFloat = 4
    private let thumbSize: CGFloat = 12

    var body: some View {
        GeometryReader { geometry in
            let width = max(geometry.size.width, 1)
            let centerY = geometry.size.height / 2
            let thumbX = CGFloat((pan + 1) / 2) * width

            ZStack {
                Capsule()
                    .fill(DAWTheme.border.opacity(0.55))
                    .frame(height: trackHeight)
                    .frame(maxWidth: .infinity)

                Rectangle()
                    .fill(DAWTheme.accent.opacity(0.35))
                    .frame(width: 1, height: trackHeight + 6)

                Circle()
                    .fill(DAWTheme.accent)
                    .frame(width: thumbSize, height: thumbSize)
                    .overlay {
                        Circle()
                            .stroke(DAWTheme.textPrimary.opacity(0.15), lineWidth: 0.5)
                    }
                    .position(x: thumbX, y: centerY)
                    .shadow(color: .black.opacity(0.2), radius: 1, y: 1)
            }
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        let x = min(max(0, value.location.x), width)
                        pan = min(1, max(-1, Double(x / width) * 2 - 1))
                    }
            )
        }
        .frame(height: 22)
        .accessibilityLabel("Pan")
        .accessibilityValue(panLabel)
    }

    private var panLabel: String {
        if abs(pan) < 0.02 { return "Center" }
        return pan < 0 ? "Left \(Int(abs(pan) * 100))%" : "Right \(Int(pan * 100))%"
    }
}

struct TrackControlButton: View {
    let title: String
    let isActive: Bool
    let activeColor: Color
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.caption2.weight(.bold))
                .foregroundStyle(isActive ? .black : DAWTheme.textSecondary)
                .frame(width: 20, height: 18)
                .background(isActive ? activeColor : DAWTheme.surfaceElevated)
                .clipShape(RoundedRectangle(cornerRadius: 4))
        }
        .buttonStyle(.plain)
    }
}