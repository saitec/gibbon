//
//  SettingsMCPPane.swift
//  Gibbon
//
//  Settings → MCP: the switch for the local MCP server that lets agents read,
//  edit and export recordings, the two chats, and every other agent.
//

import AppKit
import SwiftUI

struct MCPSettingsPane: View {
    @AppStorage(GibbonPreferences.agentServerEnabledKey) private var agentServerEnabled = true

    var body: some View {
        SettingsPage {
            Section {
                Toggle(isOn: $agentServerEnabled) {
                    SettingsControlLabel(
                        "Let your agent use Gibbon",
                        detail: "Claude, ChatGPT and other MCP clients can make films from your recordings. They get your words and a few stills. The video stays on this Mac."
                    )
                }
                .onChange(of: agentServerEnabled) { _, _ in
                    AgentServer.shared.updateForPreference()
                }
            }

            if agentServerEnabled {
                Section {
                    ForEach([Engine.claudeApp, .chatgptApp]) { app in
                        HStack(spacing: 12) {
                            Mark(app, size: 22)
                            SettingsControlLabel("\(app.name) app", detail: Desk.shared.hasMet(app) ? "Gibbon is in there. Ask it to edit your last recording." : app == .claudeApp ? "Claude asks you to press Install. That's the whole setup." : "Quit ChatGPT and open it again afterwards.")
                            Spacer()
                            Button(Desk.shared.hasMet(app) ? "Add again" : "Add Gibbon", systemImage: "plus") { app.signIn() }
                        }
                    }
                } header: { Text("Your Chat") }
                Section {
                    AgentList().padding(.vertical, Space.xs)
                } header: {
                    Text("Any Other Agent")
                }
                .transition(.blurPop)
            }
        }
        .motion(value: agentServerEnabled)
    }
}
