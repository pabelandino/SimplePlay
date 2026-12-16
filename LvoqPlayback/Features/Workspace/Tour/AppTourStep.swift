//
//  AppTourStep.swift
//  LvoqPlayback
//

import Foundation

/// One stop in the first-run coach marks.
enum AppTourStep: Int, CaseIterable, Identifiable, Sendable {
    case welcome
    case tracks
    case sections
    case transport
    case midi
    case show
    case tools
    case settings

    var id: Int { rawValue }

    var anchor: AppTourAnchorID {
        switch self {
        case .welcome: .timeline
        case .tracks: .tracks
        case .sections: .sections
        case .transport: .transport
        case .midi: .midi
        case .show: .show
        case .tools: .tools
        case .settings: .settings
        }
    }

    var symbolName: String {
        switch self {
        case .welcome: "waveform"
        case .tracks: "waveform.badge.plus"
        case .sections: "flag.fill"
        case .transport: "play.fill"
        case .midi: "pianokeys"
        case .show: "rectangle.on.rectangle"
        case .tools: "cursorarrow"
        case .settings: "gearshape"
        }
    }

    var title: String {
        switch self {
        case .welcome: L10n.AppTour.welcomeTitle
        case .tracks: L10n.AppTour.tracksTitle
        case .sections: L10n.AppTour.sectionsTitle
        case .transport: L10n.AppTour.transportTitle
        case .midi: L10n.AppTour.midiTitle
        case .show: L10n.AppTour.showTitle
        case .tools: L10n.AppTour.toolsTitle
        case .settings: L10n.AppTour.settingsStepTitle
        }
    }

    var message: String {
        switch self {
        case .welcome: L10n.AppTour.welcomeBody
        case .tracks: L10n.AppTour.tracksBody
        case .sections: L10n.AppTour.sectionsBody
        case .transport: L10n.AppTour.transportBody
        case .midi: L10n.AppTour.midiBody
        case .show: L10n.AppTour.showBody
        case .tools: L10n.AppTour.toolsBody
        case .settings: L10n.AppTour.settingsStepBody
        }
    }

    /// Short label drawn as a tappable chip inside the card.
    var highlight: String {
        switch self {
        case .welcome: L10n.AppTour.welcomeHighlight
        case .tracks: L10n.AppTour.tracksHighlight
        case .sections: L10n.AppTour.sectionsHighlight
        case .transport: L10n.AppTour.transportHighlight
        case .midi: L10n.AppTour.midiHighlight
        case .show: L10n.AppTour.showHighlight
        case .tools: L10n.AppTour.toolsHighlight
        case .settings: L10n.AppTour.settingsStepHighlight
        }
    }

    var isLast: Bool {
        self == Self.allCases.last
    }
}

enum AppTourAnchorID: Hashable, Sendable {
    case timeline
    case tracks
    case sections
    case transport
    case midi
    case show
    case tools
    case settings
}
