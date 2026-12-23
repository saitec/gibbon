//
//  SettingsAboutPane.swift
//  Gibbon
//

import AppKit
import SwiftUI

struct SettingsAboutPane: View {
    @ObservedObject private var updaterManager = UpdaterManager.shared

    private var versionText: String {
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String
        let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String

        switch (version, build) {
        case let (version?, build?):
            return "Version \(version) (\(build))"
        case let (version?, nil):
            return "Version \(version)"
        default:
            return "Version 1.0"
        }
    }

    var body: some View {
        SettingsPage {
            Section {
                VStack(spacing: Space.l) {
                    Image(nsImage: NSApp.applicationIconImage)
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                        .frame(width: 96, height: 96)
                        .shadow(color: .black.opacity(0.18), radius: 12, y: 6)

                    VStack(spacing: Space.s) {
                        Text("Gibbon")
                            .font(.dsDisplay)
                        Tag(text: versionText)
                    }

                    Text("You talk. The gibbon swings the scissors.")
                        .font(.dsCallout)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)

                    GlassEffectContainer(spacing: GlassMetrics.containerSpacing) {
                        HStack(spacing: GlassMetrics.gap) {
                            SettingsButton("Check for Updates", systemImage: "arrow.down.circle", isProminent: true) {
                                updaterManager.checkForUpdates()
                            }
                            .disabled(!updaterManager.canCheckForUpdates)

                            SettingsButton("GitHub", systemImage: "chevron.left.forwardslash.chevron.right") {
                                open("https://github.com/saitec/gibbon")
                            }

                            SettingsButton("Sloosh", systemImage: "sparkles") {
                                open("https://sloosh.ai")
                            }
                        }
                    }
                    .padding(.top, Space.xs)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, Space.xxl)
            }

            Section("Updates") {
                Toggle(isOn: Binding(
                    get: { updaterManager.automaticallyChecksForUpdates },
                    set: { updaterManager.automaticallyChecksForUpdates = $0 }
                )) {
                    SettingsControlLabel(
                        "Check for updates automatically",
                        detail: "Gibbon looks for a new version in the background and asks before installing it."
                    )
                }
            }

            Section {
                Text("Recording and the hand editor come from Screendrop by Fayaz Ahmed, given to everyone under CC0. Thank you.")
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private func open(_ string: String) {
        guard let url = URL(string: string) else { return }
        NSWorkspace.shared.open(url)
    }
}
