//
//  MenuBarView.swift
//  Gibbon
//
//  Created by Fayaz Ahmed Aralikatti on 26/04/26.
//

import AppKit
import AVFoundation
import ScreenCaptureKit
import SwiftUI

struct MenuBarView: View {
    @ObservedObject private var updaterManager = UpdaterManager.shared
    @State private var projectStore = RecordingProjectStore.shared

    var body: some View {
        Group {
            Button("Open Gibbon", systemImage: "square.grid.2x2") { CaptureLibraryModel.shared.show() }.keyboardShortcut("l", modifiers: [.command, .shift])

            Divider()

            Button("Record", systemImage: "record.circle") { RecordingPickerPresenter.shared.show() }
            Button("Record the screen now", systemImage: "macbook") { OneKey.screen() }
            Button("Record me now", systemImage: "person.fill") { OneKey.camera() }
            Menu("Take a screenshot", systemImage: "viewfinder") {
                Button("Draw an area") { CaptureCoordinator.shared.captureArea() }
                Button("Same area again") { CaptureCoordinator.shared.capturePreviousArea() }
                Button("Pick a window") { CaptureCoordinator.shared.captureWindow() }
                Button("Whole screen") { CaptureCoordinator.shared.captureFullscreen() }
                Divider()
                Button("Copy words from the screen") { CaptureCoordinator.shared.captureText() }
            }

            Divider()

            Menu("Recent", systemImage: "clock") {
                ForEach(projectStore.recentProjects) { project in Button(projectMenuTitle(for: project)) { Home.shared.open(project.session) } }
                if projectStore.projects.isEmpty { Text("Nothing yet") }
                Divider()
                Button("Bring in a movie") { chooseMovie() }
            }

            Divider()

            Button {
                openSettings(tab: .general)
            } label: {
                Label("Settings", systemImage: "gearshape")
            }
            .keyboardShortcut(",", modifiers: [.command])

            Button {
                updaterManager.checkForUpdates()
            } label: {
                Label("Check for Updates…", systemImage: "arrow.down.circle")
            }
            .disabled(!updaterManager.canCheckForUpdates)
            
            Divider()
            
            Button("Quit Gibbon") {
                NSApplication.shared.terminate(nil)
            }
            .keyboardShortcut("q")
        }
        .task {
            projectStore.reload()
        }
    }

    private func chooseMovie() {
        let panel = NSOpenPanel(); panel.allowedContentTypes = [.movie]; NSApp.activate(ignoringOtherApps: true)
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do { TinyWindow.shared.show(try TakeImport.session(from: url)) } catch { NSAlert(error: error).runModal() }
    }

    private func projectMenuTitle(for project: RecordingProjectSummary) -> String {
        let name = truncatedMenuTitle(project.displayName)
        return project.hasUnsavedDraft ? "\(name) - Unsaved" : name
    }

    private func openSettings(tab: SettingsTab) {
        SettingsWindowController.show(tab: tab)
    }

    /// Menus get unusably wide with full session names, which carry a
    /// timestamp and a uniquing suffix.
    private func truncatedMenuTitle(_ name: String) -> String {
        let limit = 34
        guard name.count > limit else { return name }
        return "\(name.prefix(limit - 1))…"
    }
}
