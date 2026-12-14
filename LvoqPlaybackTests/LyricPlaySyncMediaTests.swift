//
//  LyricPlaySyncMediaTests.swift
//  LvoqPlaybackTests
//

import Foundation
import Testing
@testable import LvoqPlayback

struct LyricPlaySyncMediaTests {
    @Test func discoversTheServiceLvoqShowActuallyPublishes() {
        #expect(LyricPlaySync.browseTypes == ["_lyriora-sync._tcp"])
        #expect(LyricPlaySync.loopbackPort == 47621)
        #expect(LyricPlaySync.loopbackHost == "127.0.0.1")
        #expect(LyricPlaySync.bonjourType == "_lvoqshow-sync._tcp")
    }

    @Test func encodesShowMediaCommandWithHideLyrics() throws {
        let assetID = UUID()
        let command = ShowMediaCommand(
            assetID: assetID,
            kind: .video,
            sectionID: UUID(),
            projectID: UUID(),
            hideLyrics: true
        )
        let message = LyricPlaySyncMessage(kind: .showMedia, showMedia: command)
        let data = try LyricPlaySyncCodec.encode(message)
        let decoded = try LyricPlaySyncCodec.decode(data)

        #expect(decoded.kind == .showMedia)
        #expect(decoded.showMedia?.assetID == assetID)
        #expect(decoded.showMedia?.kind == .video)
        #expect(decoded.showMedia?.hideLyrics == true)
    }

    @Test func decodesLegacyShowMediaWithoutHideLyrics() throws {
        let payload = """
        {"kind":"showMedia","showMedia":{"assetID":"\(UUID().uuidString)","kind":"image"}}
        """
        let decoded = try LyricPlaySyncCodec.decode(Data(payload.utf8))
        #expect(decoded.showMedia?.hideLyrics == false)
    }

    @Test func decodesShowMediaErrorResponse() throws {
        let message = LyricPlaySyncMessage(
            kind: .error,
            errorMessage: "Media asset is no longer available in Lvoq Show."
        )
        let decoded = try LyricPlaySyncCodec.decode(try LyricPlaySyncCodec.encode(message))
        #expect(decoded.kind == .error)
        #expect(decoded.errorMessage?.contains("no longer available") == true)
    }

    @Test func roundTripsMediaCatalogResponse() throws {
        let catalog = ShowMediaCatalog(items: [
            ShowMediaCatalogItem(assetID: UUID(), kind: .image, displayName: "Backdrop"),
            ShowMediaCatalogItem(assetID: UUID(), kind: .video, displayName: "Loop")
        ])
        let message = LyricPlaySyncMessage(kind: .mediaCatalogResponse, mediaCatalog: catalog)
        let decoded = try LyricPlaySyncCodec.decode(try LyricPlaySyncCodec.encode(message))

        #expect(decoded.mediaCatalog?.items.count == 2)
        #expect(decoded.mediaCatalog?.items[0].displayName == "Backdrop")
    }
}