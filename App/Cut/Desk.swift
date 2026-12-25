//  Desk.swift
//  Where Gibbon and an open chat meet. Gibbon leaves a question here, the chat picks it up over MCP and brings the answer back.
//  The chat is already signed in and already has its own connectors, so Gibbon needs neither.

import AppKit

@MainActor
final class Desk {
    static let shared = Desk()

    struct Question {
        let name, prompt, schema: String
        let pictures: [URL]
    }
    private var waiting: [(question: Question, done: CheckedContinuation<Data, any Error>)] = []
    private var shown: [String: Date] = [:]
    private var lastCall = Date.distantPast

    // MARK: Gibbon's side

    /// Waits for as long as the person takes. Stopping the film takes the question off the desk.
    func ask(_ engine: Engine, _ name: String, prompt: String, schema: String, folder: URL) async throws -> Data {
        let pictures = ((try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)) ?? []).filter {
            $0.pathExtension == "jpg" && prompt.contains($0.lastPathComponent)
        }.sorted { $0.path < $1.path }
        if Date().timeIntervalSince(lastCall) > 300 {
            engine.openChat()
            TinyWindow.shared.cutter?.waitsForChat = true
        }
        return try await withTaskCancellationHandler {
            try Task.checkCancellation()
            return try await withCheckedThrowingContinuation {
                waiting.append((Question(name: name, prompt: prompt, schema: schema, pictures: pictures), $0))
            }
        } onCancel: {
            Task { @MainActor in self.drop(name) }
        }
    }
    private func drop(_ name: String) {
        waiting.removeAll {
            if $0.question.name == name {
                $0.done.resume(throwing: CancellationError())
                return true
            }
            return false
        }
    }

    /// A new film starts with a clear desk, and nothing counts as already shown.
    func clear() {
        let old = waiting
        waiting = []
        shown = [:]
        old.forEach { $0.done.resume(throwing: CancellationError()) }
    }

    // MARK: The chat's side

    var question: Question? { waiting.first?.question }
    func touched() {
        lastCall = Date()
        TinyWindow.shared.cutter?.waitsForChat = false
    }

    func answer(_ name: String, _ value: Data) throws {
        guard let at = waiting.firstIndex(where: { $0.question.name == name }) else {
            throw CutError(
                waiting.isEmpty
                    ? "Gibbon is not waiting for an answer. Call film_progress."
                    : "Gibbon is waiting for \"\(waiting[0].question.name)\", not \"\(name)\".")
        }
        let needed =
            ((try? JSONSerialization.jsonObject(with: Data(waiting[at].question.schema.utf8))) as? [String: Any])?["required"] as? [String] ?? []
        guard let given = try? JSONSerialization.jsonObject(with: value) as? [String: Any] else {
            throw CutError("The answer must be one JSON object.")
        }
        let missing = needed.filter { given[$0] == nil }
        guard missing.isEmpty else { throw CutError("The answer is missing \(missing.joined(separator: ", ")). Send the whole object again.") }
        waiting.remove(at: at).done.resume(returning: value)
    }

    /// A chat remembers, so a picture that has not changed is not sent twice.
    func isNew(_ picture: URL) -> Bool {
        let changed = (try? picture.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate) ?? .now
        defer { shown[picture.path] = changed }
        return shown[picture.path] != changed
    }
    func isNew(rules text: String) -> Bool {
        defer { shown[text] = .distantPast }
        return shown[text] == nil
    }

    // MARK: Who has said hello

    /// Every MCP client gives its name when it connects.
    func meet(_ client: String) {
        touched()
        let engine = Engine.app(client)
        if engine == .agent { UserDefaults.standard.set(Self.name(client), forKey: Brand.Key.guest) }
        let known = UserDefaults.standard.stringArray(forKey: Brand.Key.guests) ?? []
        // Cursor says it's "cursor-vscode". The first name that fits is the one.
        if let one = Guest.allCases.first(where: { $0.goes(by: client) }), !known.contains(one.rawValue) { UserDefaults.standard.set(known + [one.rawValue], forKey: Brand.Key.guests) }
        hellos += 1
        UserDefaults.standard.set(true, forKey: Brand.Key.met + engine.rawValue)
        current = engine
    }
    private(set) var current = Engine.claudeApp
    private(set) var hellos = 0
    func hasMet(_ guest: Guest) -> Bool { UserDefaults.standard.stringArray(forKey: Brand.Key.guests)?.contains(guest.rawValue) == true }
    /// The last agent that wasn't Claude or ChatGPT, if Gibbon knows it.
    var guest: Guest? { UserDefaults.standard.string(forKey: Brand.Key.guest).flatMap { name in Guest.allCases.first { $0.name == name } } }
    /// The name is whatever the program says it is, so keep it short and on one line.
    static func name(_ client: String) -> String {
        if let known = Guest.allCases.first(where: { $0.goes(by: client) }) { return known.name }
        let clean = client.components(separatedBy: .controlCharacters.union(.newlines)).joined(separator: " ").replacingOccurrences(of: "-", with: " ").trimmingCharacters(in: .whitespaces)
        return clean.isEmpty ? "Another agent" : String((clean.prefix(1).uppercased() + clean.dropFirst()).prefix(24))
    }
    func hasMet(_ engine: Engine) -> Bool { UserDefaults.standard.bool(forKey: Brand.Key.met + engine.rawValue) }
}

extension Engine {
    nonisolated var isApp: Bool { self == .claudeApp || self == .chatgptApp || self == .agent }
    static func app(_ client: String) -> Engine {
        let name = client.lowercased()
        return ["codex", "openai", "chatgpt"].contains { name.contains($0) } ? .chatgptApp : name.isEmpty || name.contains("claude") || name.contains("anthropic") ? .claudeApp : .agent
    }
    static let line = "Use Gibbon to edit my last recording."

    private var application: URL? {
        (self == .agent ? [] : self == .claudeApp ? ["com.anthropic.claudefordesktop"] : ["com.openai.codex", "com.openai.chat"]).lazy.compactMap {
            NSWorkspace.shared.urlForApplication(withBundleIdentifier: $0)
        }.first
    }

    /// Opens a new chat with the one line to send. The person presses send; Gibbon never does it for them.
    func openChat() {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(Engine.line, forType: .string)
        if self == .claudeApp,
            let url = URL(string: "claude://claude.ai/new?q=" + (Engine.line.addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? "")),
            NSWorkspace.shared.urlForApplication(toOpen: url) != nil
        {
            NSWorkspace.shared.open(url)
        } else if let application {
            NSWorkspace.shared.openApplication(at: application, configuration: NSWorkspace.OpenConfiguration())
        }
    }

    /// Tells the app where Gibbon is. Claude shows its own "Install" sheet. ChatGPT reads a settings file it shares with Codex.
    func introduce() throws {
        guard let application else {
            NSWorkspace.shared.open(URL(string: self == .claudeApp ? "https://claude.ai/download" : "https://chatgpt.com/download")!)
            return
        }
        let program = Bundle.main.executableURL?.path ?? "/Applications/Gibbon.app/Contents/MacOS/Gibbon"
        if self == .claudeApp {
            NSWorkspace.shared.open([try Self.bundle(for: program)], withApplicationAt: application, configuration: NSWorkspace.OpenConfiguration())
        } else {
            let file = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(".codex/config.toml")
            let old = (try? String(contentsOf: file, encoding: .utf8)) ?? ""
            if !old.contains("[mcp_servers.gibbon]") {
                try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
                let quoted = String(decoding: try JSONEncoder().encode(program), as: UTF8.self).replacingOccurrences(of: "\\/", with: "/")
                try (old + (old.isEmpty || old.hasSuffix("\n") ? "" : "\n") + "\n[mcp_servers.gibbon]\ncommand = \(quoted)\nargs = [\"--mcp\"]\n")
                    .write(to: file, atomically: true, encoding: .utf8)
            }
            NSWorkspace.shared.openApplication(at: application, configuration: NSWorkspace.OpenConfiguration())
        }
    }

    /// An MCP bundle is a zip with a manifest. This one only points back at the Gibbon that made it, so it never goes stale.
    static func bundle(for program: String) throws -> URL {
        let folder = Brand.temporary("mcpb")
        let file = folder.appendingPathComponent("Gibbon.mcpb")
        let inside = folder.appendingPathComponent("bundle", isDirectory: true)
        try FileManager.default.createDirectory(at: inside.appendingPathComponent("server"), withIntermediateDirectories: true)
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0.0"
        let manifest: [String: Any] = [
            "manifest_version": "0.3", "name": "gibbon", "display_name": "Gibbon",
            "version": version.split(separator: ".").count == 3 ? version : version + ".0",
            "description": "A monkey that edits your videos. Record with Gibbon, then ask for the edit here.", "author": ["name": "Gibbon"],
            "icon": "icon.png",
            "server": ["type": "binary", "entry_point": "server/gibbon", "mcp_config": ["command": program, "args": ["--mcp"]]],
            "tools": [["name": "make_film", "description": "Turns a recording into a finished film."]], "compatibility": ["platforms": ["darwin"]],
        ]
        try JSONSerialization.data(withJSONObject: manifest, options: [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]).write(
            to: inside.appendingPathComponent("manifest.json"))
        try "#!/bin/sh\nexec '\(program.replacingOccurrences(of: "'", with: "'\\''"))' --mcp\n".write(
            to: inside.appendingPathComponent("server/gibbon"), atomically: true, encoding: .utf8)
        try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: inside.appendingPathComponent("server/gibbon").path)
        if let icon = NSApp?.applicationIconImage,
            let picture = NSBitmapImageRep(
                bitmapDataPlanes: nil, pixelsWide: 512, pixelsHigh: 512, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)
        {
            NSGraphicsContext.saveGraphicsState()
            NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: picture)
            icon.draw(in: NSRect(x: 0, y: 0, width: 512, height: 512))
            NSGraphicsContext.restoreGraphicsState()
            try picture.representation(using: .png, properties: [:])?.write(to: inside.appendingPathComponent("icon.png"))
        }
        let zip = Process()
        zip.executableURL = URL(fileURLWithPath: "/usr/bin/ditto")
        zip.arguments = ["-c", "-k", "--norsrc", inside.path, file.path]
        try zip.run()
        zip.waitUntilExit()
        guard zip.terminationStatus == 0 else { throw CutError("The Claude add-on could not be packed.") }
        return file
    }
}
