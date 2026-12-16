//
//  AppTourStore.swift
//  LvoqPlayback
//

import Foundation

/// Remembers whether the first-run tour has already been finished or skipped.
enum AppTourStore {
    private static let completedKey = "com.lvoqplayback.appTour.completed"

    static var hasCompleted: Bool {
        UserDefaults.standard.bool(forKey: completedKey)
    }

    static func markCompleted() {
        UserDefaults.standard.set(true, forKey: completedKey)
    }
}
