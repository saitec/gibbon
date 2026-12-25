//  Agents.swift
//  Who does the thinking: their logos, and how any of them gets hold of Gibbon's MCP.

import AppKit
import SwiftUI

/// The makers' own marks, in the makers' own colours. OpenAI's is only ever black or white, so it follows the text.
enum Logo: String {
    case claude, openai, cursor, meta
    private var color: String? {
        switch self { case .claude: "#D97757"; case .meta: "#0082FB"; case .openai, .cursor: nil }
    }
    var image: NSImage? {
        if let image = Self.kept[self] { return image }
        guard let file = Bundle.main.url(forResource: rawValue, withExtension: "svg", subdirectory: "Logos"), let text = try? String(contentsOf: file, encoding: .utf8),
            let image = NSImage(data: Data(text.replacingOccurrences(of: "currentColor", with: color ?? "#000000").utf8))
        else { return nil }
        image.size = NSSize(width: 16, height: 16)
        image.isTemplate = color == nil
        Self.kept[self] = image
        return image
    }
    private static var kept: [Logo: NSImage] = [:]
}

struct Mark: View {
    var logo: Logo?
    var symbol = "terminal"
    var size: CGFloat = 16
    init(_ logo: Logo?, symbol: String = "terminal", size: CGFloat = 16) { (self.logo, self.symbol, self.size) = (logo, symbol, size) }
    init(_ engine: Engine, size: CGFloat = 16) {
        let guest = Desk.shared.guest
        self.init(engine.logo ?? (engine == .agent ? guest?.logo : nil), symbol: engine == .agent ? guest?.symbol ?? "terminal" : "terminal", size: size)
    }
    var body: some View {
        Group {
            if let image = logo?.image { Image(nsImage: image).resizable().scaledToFit() } else { Image(systemName: symbol).resizable().scaledToFit().padding(size * 0.06) }
        }
        .frame(width: size, height: size).accessibilityHidden(true)
    }
}

extension Engine {
    var logo: Logo? {
        switch self { case .claudeApp, .claude: .claude; case .chatgptApp, .codex: .openai; case .agent, .other: nil }
    }
}

/// Agents that come to Gibbon over MCP, besides the Claude and ChatGPT apps.
enum Guest: String, CaseIterable, Identifiable {
    case muse, cursor, vscode, claudeCode, codex
    var id: Self { self }
    var name: String {
        switch self { case .muse: "Muse Code"; case .cursor: "Cursor"; case .vscode: "VS Code"; case .claudeCode: "Claude Code"; case .codex: "Codex" }
    }
    var logo: Logo? {
        switch self { case .muse: .meta; case .cursor: .cursor; case .vscode: nil; case .claudeCode: .claude; case .codex: .openai }
    }
    var symbol: String { self == .vscode ? "chevron.left.forwardslash.chevron.right" : "terminal" }
    /// Every client says its name when it connects.
    func goes(by client: String) -> Bool {
        let name = client.lowercased()
        return switch self {
        case .muse: name.contains("muse")
        case .cursor: name.contains("cursor")
        case .vscode: name.contains("visual studio code") || name.contains("vscode") || name.contains("copilot")
        case .claudeCode: name.contains("claude-code") || name.contains("claude code")
        case .codex: name.contains("codex")
        }
    }
    /// Cursor and VS Code have a link that opens their own "add this?" page. The person says yes there.
    func link(_ program: String) -> URL? {
        func json(_ thing: [String: Any]) -> Data { (try? JSONSerialization.data(withJSONObject: thing, options: [.sortedKeys, .withoutEscapingSlashes])) ?? Data() }
        switch self {
        case .cursor:
            var link = URLComponents(string: "cursor://anysphere.cursor-deeplink/mcp/install")!
            let code = json(["command": program, "args": [AgentSocket.relayArgument]]).base64EncodedString()
            link.percentEncodedQuery = "name=gibbon&config=" + (code.addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? "")
            return link.url
        case .vscode:
            let text = String(decoding: json(["name": "gibbon", "type": "stdio", "command": program, "args": [AgentSocket.relayArgument]]), as: UTF8.self)
            return URL(string: "vscode:mcp/install?" + (text.addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? ""))
        default: return nil
        }
    }
    /// What to paste when there is no link.
    func words(_ program: String) -> String {
        switch self {
        case .claudeCode: "claude mcp add --scope user gibbon -- \(MCP.quoted(program)) \(AgentSocket.relayArgument)"
        case .codex: "codex mcp add gibbon -- \(MCP.quoted(program)) \(AgentSocket.relayArgument)"
        case .muse: MCP.ask(program) + "\n\nMuse Code keeps these under \"mcp_servers\" in ~/.config/muse/settings.json, with \"transport\": \"stdio\". Check your own docs first, and keep everything else in that file."
        case .cursor, .vscode: MCP.settings(program)
        }
    }
    var hint: String {
        switch self {
        case .muse: "Paste it into Muse Code. It adds Gibbon by itself."
        case .cursor, .vscode: "It asks you to say yes, then it's in."
        case .claudeCode, .codex: "Paste it into Terminal once."
        }
    }
}

/// Gibbon's own MCP server, in the shapes people need it in.
enum MCP {
    /// The relay is this very app run with `--mcp`, so it's right for whichever copy shows it.
    static var program: String { Bundle.main.executableURL?.path ?? "/Applications/Gibbon.app/Contents/MacOS/Gibbon" }
    static func quoted(_ path: String) -> String { "'\(path.replacingOccurrences(of: "'", with: "'\\''"))'" }
    static func settings(_ program: String) -> String {
        let all: [String: Any] = ["mcpServers": ["gibbon": ["command": program, "args": [AgentSocket.relayArgument]]]]
        return (try? JSONSerialization.data(withJSONObject: all, options: [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes])).map { String(decoding: $0, as: UTF8.self) } ?? ""
    }
    /// For any agent at all: they know best where their own settings live.
    static func ask(_ program: String) -> String {
        "Add an MCP server called gibbon to your own settings. It runs on this Mac over stdio.\nCommand: \(program)\nArgument: \(AgentSocket.relayArgument)\nThen tell me how to reload you, if you need it. After that I'll say: \(Engine.line)"
    }
    static func turnOn() {
        UserDefaults.standard.set(true, forKey: GibbonPreferences.agentServerEnabledKey)
        AgentServer.shared.updateForPreference()
    }
    static func copy(_ text: String) {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(text, forType: .string)
    }
}

/// Everybody who can come and work here, and the MCP to give to the rest.
struct AgentList: View {
    @State private var copied = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            VStack(spacing: 6) { ForEach(Guest.allCases) { row($0) } }
            VStack(alignment: .leading, spacing: 10) {
                Text("Gibbon's MCP, for any other agent").font(.system(size: 15, weight: .bold))
                Text(MCP.settings(MCP.program)).font(.system(size: 11.5, design: .monospaced)).lineSpacing(2).textSelection(.enabled).fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading).padding(12).background(.primary.opacity(0.06), in: .rect(cornerRadius: 14))
                HStack(spacing: 8) {
                    key("settings", "Copy the settings", "curlybraces") { MCP.settings(MCP.program) }
                    key("ask", "Copy a message for it", "text.bubble") { MCP.ask(MCP.program) }
                }
                Text("Paste the message into your agent and it sets itself up. Agents that only live on the web, like the Muse assistant, can't reach your Mac.").font(.system(size: 13)).foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
    private func row(_ guest: Guest) -> some View {
        // Gibbon hears the hello by itself, so the row just looks now and then.
        TimelineView(.periodic(from: .now, by: 1)) { _ in
            let here = Desk.shared.hasMet(guest), link = guest.link(MCP.program).flatMap { NSWorkspace.shared.urlForApplication(toOpen: $0) == nil ? nil : $0 }
            HStack(spacing: 12) {
                Mark(guest.logo, symbol: guest.symbol, size: 22)
                VStack(alignment: .leading, spacing: 1) {
                    Text(guest.name).font(.system(size: 15, weight: .semibold))
                    Text(here ? "Connected" : link == nil && guest.link(MCP.program) != nil ? "Paste it into its MCP settings." : guest.hint).font(.system(size: 13)).foregroundStyle(.secondary)
                }
                Spacer(minLength: 8)
                if here { Image(systemName: "checkmark.circle.fill").foregroundStyle(.green).accessibilityLabel("Connected") }
                if let link { Button("Add", systemImage: "plus") { MCP.turnOn(); NSWorkspace.shared.open(link) }.buttonStyle(.glass) } else { key(guest.rawValue, "Copy", "doc.on.doc") { guest.words(MCP.program) } }
            }
            .padding(.horizontal, 12).frame(height: 52).background(.primary.opacity(0.05), in: .rect(cornerRadius: 14))
        }
    }
    private func key(_ id: String, _ title: String, _ icon: String, _ text: @escaping () -> String) -> some View {
        Button(copied == id ? "Copied" : title, systemImage: copied == id ? "checkmark" : icon) {
            MCP.turnOn()
            MCP.copy(text())
            copied = id
            Task {
                try? await Task.sleep(for: .seconds(1.6))
                if copied == id { copied = "" }
            }
        }
        .buttonStyle(.glass).contentTransition(.symbolEffect(.replace))
    }
}

struct AgentSheet: View {
    /// An agent has said hello since the sheet opened.
    let joined: () -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var hellos = Desk.shared.hellos

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 5) {
                Text("Bring your own agent").font(.system(size: 28, weight: .bold)).tracking(-0.7)
                Text("Any agent on this Mac can make the film, on your own plan. Gibbon notices when it says hello.").font(.system(size: 15)).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            }
            AgentList()
            HStack {
                Spacer()
                Button("Done", systemImage: "checkmark") { dismiss() }.buttonStyle(.glassProminent).controlSize(.extraLarge).keyboardShortcut(.defaultAction)
            }
        }
        .padding(26).frame(width: 540)
        .task {
            while !Task.isCancelled {
                try? await Task.sleep(for: .milliseconds(500))
                guard Desk.shared.hellos != hellos else { continue }
                hellos = Desk.shared.hellos
                joined()
            }
        }
    }
}
