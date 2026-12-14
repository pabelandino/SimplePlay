//
//  ShowMediaPickerViews.swift
//  LvoqPlayback
//

import SwiftUI

struct ShowMediaUsage: Equatable, Identifiable, Hashable {
    let id: UUID
    let name: String
}

struct ShowMediaAssignmentState: Equatable {
    let isSelectedHere: Bool
    let usages: [ShowMediaUsage]

    var isAvailable: Bool { usages.isEmpty }
}

enum ShowMediaAssignment {
    static func state(
        assetID: UUID,
        currentSectionID: UUID,
        sections: [ArrangementSection]
    ) -> ShowMediaAssignmentState {
        var seen = Set<UUID>()
        var usages: [ShowMediaUsage] = []

        for section in sections where section.showMediaAssetID == assetID {
            guard seen.insert(section.id).inserted else { continue }
            usages.append(ShowMediaUsage(id: section.id, name: section.name))
        }

        return ShowMediaAssignmentState(
            isSelectedHere: usages.contains(where: { $0.id == currentSectionID }),
            usages: usages
        )
    }
}

struct ShowMediaPickerCard: View {
    let item: ShowMediaCatalogItem
    let assignment: ShowMediaAssignmentState
    let onSelect: () -> Void

    private var iconName: String {
        switch item.kind {
        case .image: "photo"
        case .video: "play.rectangle"
        }
    }

    var body: some View {
        Button(action: onSelect) {
            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .center, spacing: 10) {
                    Image(systemName: iconName)
                        .font(.caption.bold())
                        .foregroundStyle(DAWTheme.textPrimary)
                        .frame(width: 28, height: 28)
                        .background(DAWTheme.surface)
                        .clipShape(.rect(cornerRadius: 7))

                    Text(item.kind == .image ? L10n.Media.imageBadge : L10n.Media.videoBadge)
                        .font(.caption)
                        .foregroundStyle(DAWTheme.textSecondary)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(DAWTheme.background.opacity(0.55))
                        .clipShape(Capsule())

                    Spacer(minLength: 0)

                    selectionIndicator
                }

                Text(item.displayName)
                    .font(.body)
                    .foregroundStyle(DAWTheme.textPrimary)
                    .multilineTextAlignment(.leading)
                    .lineLimit(3)
                    .frame(maxWidth: .infinity, alignment: .leading)

                if !assignment.usages.isEmpty {
                    usageChips
                }
            }
            .padding(14)
            .frame(maxWidth: .infinity, minHeight: 44, alignment: .topLeading)
            .background(cardBackground)
            .clipShape(.rect(cornerRadius: DAWGlassChrome.panelCornerRadius))
            .overlay {
                RoundedRectangle(cornerRadius: DAWGlassChrome.panelCornerRadius, style: .continuous)
                    .stroke(cardBorder, lineWidth: assignment.isSelectedHere ? 1.5 : 1)
            }
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private var selectionIndicator: some View {
        if assignment.isSelectedHere {
            Image(systemName: "checkmark.circle.fill")
                .foregroundStyle(DAWTheme.playhead)
        } else if !assignment.isAvailable {
            Image(systemName: "link")
                .foregroundStyle(DAWTheme.textSecondary)
        }
    }

    private var cardBackground: Color {
        if assignment.isSelectedHere {
            return DAWTheme.playhead.opacity(0.12)
        }
        return DAWTheme.surfaceElevated
    }

    private var cardBorder: Color {
        assignment.isSelectedHere ? DAWTheme.playhead : DAWTheme.border
    }

    private var usageChips: some View {
        HStack(alignment: .firstTextBaseline, spacing: 6) {
            Image(systemName: "link")
                .font(.caption)
                .foregroundStyle(assignment.isSelectedHere ? DAWTheme.playhead : DAWTheme.accent)

            Text(assignment.usages.map(\.name).joined(separator: " · "))
                .font(.caption.bold())
                .foregroundStyle(assignment.isSelectedHere ? DAWTheme.playhead : DAWTheme.accent)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

private enum ShowMediaPickerFilter: Hashable {
    case all
    case image
    case video
}

struct ShowMediaPickerList: View {
    @Bindable var viewModel: WorkspaceViewModel
    let sectionID: UUID
    let catalog: ShowMediaCatalog

    @State private var filter: ShowMediaPickerFilter = .all

    private var filteredItems: [ShowMediaCatalogItem] {
        switch filter {
        case .all:
            return catalog.items
        case .image:
            return catalog.items.filter { $0.kind == .image }
        case .video:
            return catalog.items.filter { $0.kind == .video }
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Picker(L10n.Media.filter, selection: $filter) {
                Text(L10n.Media.filterAll).tag(ShowMediaPickerFilter.all)
                Text(L10n.Media.filterImages).tag(ShowMediaPickerFilter.image)
                Text(L10n.Media.filterVideos).tag(ShowMediaPickerFilter.video)
            }
            .pickerStyle(.segmented)

            LazyVStack(spacing: 10) {
                ForEach(filteredItems) { item in
                    let assignment = viewModel.showMediaAssignmentState(item: item, for: sectionID)
                    ShowMediaPickerCard(item: item, assignment: assignment) {
                        viewModel.assignShowMedia(sectionID: sectionID, item: item)
                    }
                }
            }
        }
    }
}