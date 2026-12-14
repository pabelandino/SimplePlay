//
//  ProjectFilePanel.swift
//  LvoqPlayback
//

import Foundation

#if os(macOS)
import AppKit
import UniformTypeIdentifiers

enum ProjectFilePanel {
    static func chooseSaveURL(defaultName: String) -> URL? {
        NSApp.activate(ignoringOtherApps: true)
        let panel = NSSavePanel()
        panel.canCreateDirectories = true
        panel.isExtensionHidden = false
        panel.allowedContentTypes = [.lvoqPlayProject, .simplePlayProject]
        panel.nameFieldStringValue = sanitizedSaveFileName(defaultName)
        panel.prompt = L10n.Panel.save
        panel.title = L10n.Panel.saveTitle
        let response = panel.runModal()
        guard response == .OK, let url = panel.url else { return nil }
        _ = url.startAccessingSecurityScopedResource()
        return url
    }

    private static func sanitizedSaveFileName(_ name: String) -> String {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let base = trimmed.isEmpty ? "Untitled" : trimmed
        let ext = ".\(ProjectPersistenceService.packageExtension)"
        if base.lowercased().hasSuffix(ext) {
            return String(base.dropLast(ext.count))
        }
        let pathExtension = URL(fileURLWithPath: base).pathExtension
        if !pathExtension.isEmpty {
            return (base as NSString).deletingPathExtension
        }
        return base
    }

    static func chooseOpenURL() -> URL? {
        NSApp.activate(ignoringOtherApps: true)
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.canChooseFiles = true
        panel.allowsOtherFileTypes = true
        panel.treatsFilePackagesAsDirectories = true
        panel.allowsMultipleSelection = false
        panel.prompt = L10n.Panel.open
        panel.title = L10n.Panel.openTitle
        guard panel.runModal() == .OK, let url = panel.url else { return nil }
        _ = url.startAccessingSecurityScopedResource()
        return url
    }

    static func chooseAudioFilesForImport() -> [URL]? {
        NSApp.activate(ignoringOtherApps: true)
        let panel = NSOpenPanel()
        panel.canChooseFiles = true
        panel.canChooseDirectories = false
        panel.allowsMultipleSelection = true
        panel.allowsOtherFileTypes = false
        panel.allowedContentTypes = SupportedAudioFormats.filePickerTypes
        panel.prompt = L10n.Panel.importLabel
        panel.title = L10n.Panel.importFilesTitle
        guard panel.runModal() == .OK else { return nil }
        return panel.urls
    }

    static func chooseFolderForImport() -> URL? {
        let panel = NSOpenPanel()
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.allowsMultipleSelection = false
        panel.allowsOtherFileTypes = false
        panel.allowedContentTypes = SupportedAudioFormats.folderPickerTypes
        panel.prompt = L10n.Panel.importLabel
        panel.title = L10n.Panel.importFolderTitle
        guard panel.runModal() == .OK else { return nil }
        return panel.url
    }
}
#endif
