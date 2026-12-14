//
//  ShowMediaLinkValidationTests.swift
//  LvoqPlaybackTests
//

import Foundation
import Testing
@testable import LvoqPlayback

@MainActor
struct ShowMediaLinkValidationTests {
    @Test func detectsMissingMediaInCatalog() {
        let assetID = UUID()
        let viewModel = WorkspaceViewModel()
        let section = ArrangementSection(
            name: "Chorus",
            startTime: 0,
            endTime: 4,
            colorHex: "#FF0000",
            showMediaAssetID: assetID,
            showMediaKind: .video,
            showMediaDisplayName: "Loop"
        )
        viewModel.project.sections = [section]
        viewModel.showMediaCatalog = ShowMediaCatalog(items: [])

        #expect(viewModel.showMediaIsMissingFromCatalog(section))
        #expect(viewModel.showMediaLabel(for: section, catalog: viewModel.showMediaCatalog).contains("Loop"))
    }
}