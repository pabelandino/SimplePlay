//
//  LvoqPlaybackProjectFileDocument.swift
//  LvoqPlayback
//

import SwiftUI
import UniformTypeIdentifiers

struct LvoqPlaybackProjectFileDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.lvoqPlayProject, .simplePlayProject] }
    static var writableContentTypes: [UTType] { [.lvoqPlayProject] }

    var data: Data

    init(data: Data) {
        self.data = data
    }

    init(configuration: ReadConfiguration) throws {
        guard let data = configuration.file.regularFileContents else {
            throw LvoqPlaybackProjectArchiveError.invalidArchive
        }
        self.data = data
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: data)
    }
}
