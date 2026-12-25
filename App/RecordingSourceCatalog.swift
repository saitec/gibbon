//
//  RecordingSourceCatalog.swift
//  Gibbon
//
//  Created by Codex on 05/05/26.
//

import AppKit
import Observation
import ScreenCaptureKit

@MainActor
@Observable
final class RecordingSourceCatalog {
    static let shared = RecordingSourceCatalog()

    private(set) var displays: [SCDisplay] = []
    private(set) var windows: [SCWindow] = []
    private(set) var isLoading = false
    private(set) var errorMessage: String?

    private init() {}

    @ObservationIgnored private var reading: Task<Void, Never>?
    /// Asking while it is already reading waits for that answer, so nobody works with an empty list.
    func refresh() async {
        if let reading { return await reading.value }
        let task = Task { await read() }
        reading = task
        await task.value
        reading = nil
    }
    private func read() async {
        isLoading = true
        errorMessage = nil

        do {
            let content = try await ScreenRecordingCapture.availableContent()
            displays = content.displays
            windows = Self.filteredWindows(from: content)
        } catch {
            displays = []
            windows = []
            errorMessage = error.localizedDescription
        }

        isLoading = false
    }

    static func displayTitle(_ display: SCDisplay, index: Int) -> String {
        let resolution = "\(display.width)x\(display.height)"
        let name = displayName(for: display.displayID) ?? "Display \(index + 1)"
        return "\(name) (\(resolution))"
    }

    static func windowTitle(_ window: SCWindow) -> String {
        let appName = window.owningApplication?.applicationName ?? "Unknown"
        guard let title = window.title, !title.isEmpty else {
            return appName
        }

        return "\(appName) - \(title)"
    }

    static func filteredWindows(from content: SCShareableContent) -> [SCWindow] {
        let ownBundleID = Bundle.main.bundleIdentifier
        let includesAppWindows = PreviewWindowCaptureExclusion.includesAppWindowsInCaptures

        return content.windows
            .filter { window in
                guard window.isOnScreen,
                      window.windowLayer == 0,
                      window.frame.width >= 160,
                      window.frame.height >= 100,
                      let app = window.owningApplication,
                      (includesAppWindows || app.bundleIdentifier != ownBundleID),
                      !isPartOfTheMac(app: app.bundleIdentifier, title: window.title) else {
                    return false
                }

                return true
            }
            .sorted { lhs, rhs in
                windowTitle(lhs).localizedCaseInsensitiveCompare(windowTitle(rhs)) == .orderedAscending
            }
    }

    /// The Dock, the wallpaper and menu bar pieces, never somebody's app: Docker and a page about batteries are real windows.
    nonisolated static func isPartOfTheMac(app: String, title: String?) -> Bool {
        let app = app.lowercased(), title = (title ?? "").trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard app.hasPrefix("com.apple.") else { return false }
        if ["controlcenter", "notificationcenter", "systemuiserver", "dock", "wallpaper", "windowmanager", "spotlight"].contains(where: app.contains) { return true }
        if title.isEmpty { return app == "com.apple.finder" }
        return title.hasPrefix("item-") || ["backstop", "menubar", "underbelly", "wallpaper", "bentobox", "battery", "clock", "wi-fi", "wifi", "forecast", "symbol"].contains(title) && app != "com.apple.safari"
    }

    private static func displayName(for displayID: CGDirectDisplayID) -> String? {
        NSScreen.screens.first { screen in
            guard let screenNumber = screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber else {
                return false
            }

            return CGDirectDisplayID(screenNumber.uint32Value) == displayID
        }?.localizedName
    }
}
