//
//  TimelineScaleControls.swift
//  LvoqPlayback
//

import SwiftUI

/// Collapsible zoom + track-height controls for the transport bar.
struct TimelineScaleControls: View {
    @Bindable var viewModel: WorkspaceViewModel
    var isCompact: Bool
    var usesPhoneDock: Bool
    @Binding var isExpanded: Bool
    var showsPanel: Bool = true
    var showsToggleButton: Bool = true

    private var buttonSize: CGFloat {
        usesPhoneDock ? 40 : (isCompact ? 30 : 34)
    }

    private var buttonCornerRadius: CGFloat {
        usesPhoneDock ? 10 : 8
    }

    var body: some View {
        Group {
            if showsPanel && isExpanded {
                scalePanel
            }

            if showsToggleButton {
                TransportToolbarButton(
                    systemName: isExpanded ? "xmark" : "arrow.up.left.and.arrow.down.right",
                    isActive: isExpanded,
                    size: buttonSize,
                    cornerRadius: buttonCornerRadius,
                    accessibilityLabel: isExpanded ? L10n.Timeline.hideScale : L10n.Timeline.showScale
                ) {
                    withAnimation(.easeInOut(duration: 0.18)) {
                        isExpanded.toggle()
                    }
                }
            }
        }
    }

    private var scalePanel: some View {
        HStack(alignment: .center, spacing: 8) {
            zoomSection

            panelDivider

            trackHeightSection
        }
        .fixedSize(horizontal: true, vertical: true)
        .controlSize(.mini)
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(DAWTheme.background.opacity(0.55))
        .clipShape(RoundedRectangle(cornerRadius: 8))
        .overlay {
            RoundedRectangle(cornerRadius: 8)
                .stroke(DAWTheme.border, lineWidth: 1)
        }
    }

    private var panelDivider: some View {
        Rectangle()
            .fill(DAWTheme.border)
            .frame(width: 1, height: 18)
    }

    private var zoomSection: some View {
        VStack(alignment: .leading, spacing: 2) {
            sectionLabel(L10n.Timeline.zoom)

            HStack(spacing: 4) {
                scaleIconButton(systemName: "minus.magnifyingglass") {
                    viewModel.zoomOutOneStep()
                }

                Slider(
                    value: Binding(
                        get: { viewModel.timelineZoomSliderPosition() },
                        set: { viewModel.setTimelineZoomFromSliderPosition($0) }
                    ),
                    in: 0...1
                )
                .frame(width: isCompact ? 48 : 64)

                scaleIconButton(systemName: "plus.magnifyingglass") {
                    viewModel.zoomInOneStep()
                }

                if !isCompact || !usesPhoneDock {
                    Button(L10n.Common.fit) {
                        viewModel.zoomToFitTimeline()
                    }
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(DAWTheme.textSecondary)
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private var trackHeightSection: some View {
        VStack(alignment: .leading, spacing: 2) {
            sectionLabel(L10n.Timeline.tracks)

            HStack(spacing: 4) {
                scaleIconButton(systemName: "arrow.down.to.line.compact") {
                    nudgeTrackRowZoom(by: 0.88)
                }

                Slider(
                    value: Binding(
                        get: { viewModel.trackRowZoom },
                        set: { viewModel.setTrackRowZoom($0) }
                    ),
                    in: DAWTheme.minTrackRowZoom...DAWTheme.maxTrackRowZoom
                )
                .frame(width: isCompact ? 40 : 52)

                scaleIconButton(systemName: "arrow.up.to.line.compact") {
                    nudgeTrackRowZoom(by: 1.12)
                }

                Text("\(Int((viewModel.trackRowZoom * 100).rounded()))%")
                    .font(.system(size: 9, weight: .semibold, design: .monospaced))
                    .foregroundStyle(DAWTheme.textSecondary)
                    .frame(minWidth: 28, alignment: .trailing)
                    .accessibilityLabel(L10n.Timeline.trackHeight(Int((viewModel.trackRowZoom * 100).rounded())))
            }
        }
    }

    private func sectionLabel(_ title: String) -> some View {
        Text(title)
            .font(.system(size: 9, weight: .bold))
            .foregroundStyle(DAWTheme.textSecondary)
            .lineLimit(1)
    }

    private func nudgeTrackRowZoom(by factor: Double) {
        viewModel.setTrackRowZoom(viewModel.trackRowZoom * factor)
    }

    private func scaleIconButton(systemName: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: usesPhoneDock ? 13 : 10, weight: .semibold))
                .foregroundStyle(DAWTheme.textPrimary)
                .frame(width: usesPhoneDock ? 26 : 18, height: usesPhoneDock ? 26 : 18)
                .background(DAWTheme.surfaceElevated.opacity(0.85))
                .clipShape(RoundedRectangle(cornerRadius: 4))
        }
        .buttonStyle(.plain)
    }
}
