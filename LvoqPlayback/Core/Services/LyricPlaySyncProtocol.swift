//
//  LyricPlaySyncProtocol.swift
//  LvoqPlayback
//
//  Shared wire format with Lvoq Show (keep both copies in sync).
//

import Foundation

enum LyricPlaySync {
    /// Renamed type. Lvoq Show does not advertise this yet.
    static let bonjourType = "_lvoqshow-sync._tcp"
    /// Type the running Lvoq Show build publishes. Browsing the renamed type
    /// is denied by mDNS and stalls discovery of this service.
    static let legacyBonjourType = "_lyriora-sync._tcp"
    static let browseTypes = [legacyBonjourType]
    static let bonjourDomain = "local."
    static let serviceName = "Lvoq Show"
    /// Port Lvoq Show binds so a companion on the same Mac can connect when Bonjour is denied.
    static let loopbackPort: UInt16 = 47621
    static let loopbackHost = "127.0.0.1"
}

enum LyricPlaySyncMessageKind: String, Codable, Sendable {
    case catalogRequest
    case catalogResponse
    case showSlide
    case linkSection
    case linkSectionAck
    case mediaCatalogRequest
    case mediaCatalogResponse
    case showMedia
    case presence
    case presenceAck
    case error
}

enum LyricPlaySyncMediaKind: String, Codable, Sendable {
    case image
    case video
}

struct LyricPlaySyncMessage: Codable, Sendable {
    var kind: LyricPlaySyncMessageKind
    var catalog: LyricSlideCatalog?
    var showSlide: ShowSlideCommand?
    var linkSection: LinkSectionCommand?
    var mediaCatalog: ShowMediaCatalog?
    var showMedia: ShowMediaCommand?
    var errorMessage: String?
}

struct LyricSlideCatalog: Codable, Sendable {
    var lyricID: UUID
    var lyricTitle: String
    var slides: [LyricSlideCatalogItem]

    func clearingSectionLinks(_ sectionID: UUID) -> LyricSlideCatalog {
        var copy = self
        copy.slides = slides.map { item in
            var next = item
            if next.linkedSectionID == sectionID {
                next.linkedSectionID = nil
            }
            return next
        }
        return copy
    }
}

struct LyricSlideCatalogItem: Codable, Sendable, Identifiable, Hashable {
    var id: UUID { slideID }
    let slideID: UUID
    let order: Int
    /// Short single-line summary for compact UI.
    let preview: String
    /// Full slide lyrics for assignment pickers.
    let text: String
    let tag: String
    var linkedSectionID: UUID?

    var displayText: String {
        let body = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if !body.isEmpty { return body }
        return preview.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    init(
        slideID: UUID,
        order: Int,
        preview: String,
        text: String,
        tag: String,
        linkedSectionID: UUID? = nil
    ) {
        self.slideID = slideID
        self.order = order
        self.preview = preview
        self.text = text
        self.tag = tag
        self.linkedSectionID = linkedSectionID
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        slideID = try container.decode(UUID.self, forKey: .slideID)
        order = try container.decode(Int.self, forKey: .order)
        preview = try container.decode(String.self, forKey: .preview)
        text = try container.decodeIfPresent(String.self, forKey: .text) ?? preview
        tag = try container.decodeIfPresent(String.self, forKey: .tag) ?? "unknown"
        linkedSectionID = try container.decodeIfPresent(UUID.self, forKey: .linkedSectionID)
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(slideID, forKey: .slideID)
        try container.encode(order, forKey: .order)
        try container.encode(preview, forKey: .preview)
        try container.encode(text, forKey: .text)
        try container.encode(tag, forKey: .tag)
        try container.encodeIfPresent(linkedSectionID, forKey: .linkedSectionID)
    }

    private enum CodingKeys: String, CodingKey {
        case slideID, order, preview, text, tag, linkedSectionID
    }
}

struct ShowSlideCommand: Codable, Sendable {
    let lyricID: UUID
    let slideID: UUID
    let sectionID: UUID?
    let projectID: UUID?
}

struct LinkSectionCommand: Codable, Sendable {
    let lyricID: UUID
    let slideID: UUID
    let sectionID: UUID
    let projectID: UUID?
    let projectName: String?
}

struct ShowMediaCatalogItem: Codable, Sendable, Identifiable, Hashable {
    var id: UUID { assetID }
    let assetID: UUID
    let kind: LyricPlaySyncMediaKind
    let displayName: String
}

struct ShowMediaCatalog: Codable, Sendable {
    var items: [ShowMediaCatalogItem]
}

struct ShowMediaCommand: Codable, Sendable {
    let assetID: UUID
    let kind: LyricPlaySyncMediaKind
    let sectionID: UUID?
    let projectID: UUID?
    /// When true, Lvoq Show hides lyric text and only presents the media background.
    let hideLyrics: Bool

    init(
        assetID: UUID,
        kind: LyricPlaySyncMediaKind,
        sectionID: UUID? = nil,
        projectID: UUID? = nil,
        hideLyrics: Bool = false
    ) {
        self.assetID = assetID
        self.kind = kind
        self.sectionID = sectionID
        self.projectID = projectID
        self.hideLyrics = hideLyrics
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        assetID = try container.decode(UUID.self, forKey: .assetID)
        kind = try container.decode(LyricPlaySyncMediaKind.self, forKey: .kind)
        sectionID = try container.decodeIfPresent(UUID.self, forKey: .sectionID)
        projectID = try container.decodeIfPresent(UUID.self, forKey: .projectID)
        hideLyrics = try container.decodeIfPresent(Bool.self, forKey: .hideLyrics) ?? false
    }

    private enum CodingKeys: String, CodingKey {
        case assetID, kind, sectionID, projectID, hideLyrics
    }
}

enum LyricPlaySyncCodec {
    private static let encoder: JSONEncoder = {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        return encoder
    }()

    private static let decoder = JSONDecoder()

    static func encode(_ message: LyricPlaySyncMessage) throws -> Data {
        var payload = try encoder.encode(message)
        payload.append(0x0A)
        return payload
    }

    static func decode(_ data: Data) throws -> LyricPlaySyncMessage {
        guard var string = String(data: data, encoding: .utf8) else {
            throw DecodingError.dataCorrupted(.init(codingPath: [], debugDescription: "Invalid UTF-8 payload."))
        }
        string = string.trimmingCharacters(in: .whitespacesAndNewlines)
        return try decoder.decode(LyricPlaySyncMessage.self, from: Data(string.utf8))
    }
}
