//
//  UpdaterManager.swift
//  Gibbon
//
//  Gibbon has no update feed yet. The original pointed Sparkle at Screendrop's
//  releases, which would have replaced this app with that one.
//

import Combine
import Foundation

@MainActor
final class UpdaterManager: NSObject, ObservableObject {
    static let shared = UpdaterManager()
    @Published var canCheckForUpdates = false
    @Published private(set) var availableUpdateVersion: String?
    var automaticallyChecksForUpdates = false
    func start() {}
    func checkForUpdateInformation() {}
    func checkForUpdates() {}
}
