//
//  LvoqPlaybackProjectType.swift
//  LvoqPlayback
//

import UniformTypeIdentifiers

extension UTType {
    /// Primary save type — default extension `.lvoqplay`.
    static let lvoqPlayProject = UTType(exportedAs: "com.lvoqplayback.project", conformingTo: .data)

    /// Opens legacy `.simpleplay` / `.lvoqplayback` bundles.
    static let simplePlayProject = UTType(exportedAs: "com.pabel.simpleplay.project", conformingTo: .data)
}

enum LvoqPlaybackProjectType {
    static let fileExtension = "lvoqplay"
    /// Older project bundles still open via the document type tag list.
    static let legacyFileExtensions = ["simpleplay", "lvoqplayback"]

    static let supportedFileExtensions: [String] = [fileExtension] + legacyFileExtensions

    static func isSupportedProjectFileExtension(_ ext: String) -> Bool {
        supportedFileExtensions.contains(ext.lowercased())
    }
}
