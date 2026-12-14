//
//  SectionMediaLinkSheet.swift
//  LvoqPlayback
//

import SwiftUI

struct SectionMediaLinkSheet: View {
    @Bindable var viewModel: WorkspaceViewModel
    let section: ArrangementSection

    @Environment(\.dismiss) private var dismiss

    private var liveSection: ArrangementSection {
        viewModel.project.sections.first(where: { $0.id == section.id }) ?? section
    }

    var body: some View {
        VStack(spacing: 0) {
            header
                .zIndex(1)

            Group {
                if viewModel.isLoadingShowMediaCatalog, viewModel.showMediaCatalog == nil {
                    ProgressView(L10n.Media.loading)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else if let catalog = viewModel.showMediaCatalog {
                    catalogContent(catalog)
                } else {
                    unavailableState
                }
            }
        }
        .background(DAWTheme.background)
        .dawGlassBorder(cornerRadius: DAWGlassChrome.windowCornerRadius, lineWidth: 1.25)
        .preferredColorScheme(.dark)
        .task {
            await viewModel.refreshShowMediaCatalog()
        }
#if os(iOS)
        .presentationDragIndicator(.visible)
        .presentationCornerRadius(DAWGlassChrome.windowCornerRadius)
#endif
#if os(macOS)
        .frame(minWidth: 520, idealWidth: 640, minHeight: 480, idealHeight: 640)
#endif
    }

    private var header: some View {
        HStack(alignment: .center, spacing: 16) {
            VStack(alignment: .leading, spacing: 3) {
                Text(L10n.Media.assignTitle)
                    .font(.title3.bold())
                    .foregroundStyle(DAWTheme.textPrimary)

                Text(headerSubtitle)
                    .font(.caption)
                    .foregroundStyle(DAWTheme.textSecondary)
                    .lineLimit(2)
            }

            Spacer(minLength: 0)

            if liveSection.hasShowMediaLink {
                Button(L10n.Media.clearLink, role: .destructive, action: clearLink)
                    .buttonStyle(DAWSecondaryButtonStyle())
            }

            Button(L10n.Common.close, action: dismiss.callAsFunction)
                .buttonStyle(DAWPrimaryButtonStyle())
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 16)
        .dawSettingsHeaderChrome()
    }

    private var headerSubtitle: String {
        if let catalog = viewModel.showMediaCatalog {
            return L10n.Media.header(section: liveSection.name, count: catalog.items.count)
        }
        return L10n.Media.linkToSection(liveSection.name)
    }

    private func catalogContent(_ catalog: ShowMediaCatalog) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text(L10n.Media.tapItem(liveSection.name))
                    .font(.caption)
                    .foregroundStyle(DAWTheme.textSecondary)

                if catalog.items.isEmpty {
                    Text(L10n.Media.emptyLibrary)
                        .font(.subheadline)
                        .foregroundStyle(DAWTheme.textSecondary)
                } else {
                    ShowMediaPickerList(
                        viewModel: viewModel,
                        sectionID: section.id,
                        catalog: catalog
                    )
                }
            }
            .padding(16)
        }
        .scrollContentBackground(.hidden)
        .background(DAWTheme.background)
    }

    private var unavailableState: some View {
        ContentUnavailableView {
            Label(L10n.Media.notFound, systemImage: "wifi.exclamationmark")
        } description: {
            Text(viewModel.showMediaSyncErrorMessage ?? L10n.Media.notFoundBody)
        } actions: {
            Button(L10n.Common.retry) {
                Task { await viewModel.refreshShowMediaCatalog() }
            }
            .buttonStyle(DAWPrimaryButtonStyle())
        }
    }

    private func clearLink() {
        viewModel.clearShowMediaLink(for: section.id)
    }
}