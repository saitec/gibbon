//  Harness.swift
//  Runs the person's own agent as a separate program: Claude Code, Codex, or any command they give.
//  Gibbon never sees, asks for or stores a token: signing in happens in those programs.

import AppKit

nonisolated enum Engine: String, CaseIterable, Identifiable, Sendable {
    /// The apps come to Gibbon over MCP, see Desk.swift. The rest are programs Gibbon runs itself.
    /// `other` is any program that reads a question and prints an answer, run by the command the person typed.
    /// `agent` is any other MCP agent: Muse Code, Cursor, or one nobody has heard of yet. It gives its own name.
    case claudeApp, chatgptApp, claude, codex, agent, other
    var id: Self { self }
    var name: String {
        switch self {
        case .claudeApp: "Claude"
        case .chatgptApp: "ChatGPT"
        case .claude: "Claude Code"
        case .codex: "Codex"
        case .agent: UserDefaults.standard.string(forKey: Brand.Key.guest) ?? "Another agent"
        case .other: "Your agent"
        }
    }
    var program: String { rawValue }
    static var command: String {
        get { UserDefaults.standard.string(forKey: Brand.Key.command) ?? "" }
        set { UserDefaults.standard.set(newValue.trimmingCharacters(in: .whitespacesAndNewlines), forKey: Brand.Key.command) }
    }

    /// Apps opened from Finder do not get the shell's PATH, so look where the installers put them.
    var url: URL? {
        if isApp { return nil }
        if self == .other { return Engine.command.isEmpty ? nil : URL(fileURLWithPath: "/bin/zsh") }
        let home = NSHomeDirectory()
        return [
            "\(home)/.local/bin", "\(home)/.claude/local", "/opt/homebrew/bin", "/usr/local/bin", "\(home)/.npm-global/bin", "\(home)/.bun/bin",
            "\(home)/.volta/bin",
        ]
        .map { URL(fileURLWithPath: $0).appendingPathComponent(program) }
        .first { FileManager.default.isExecutableFile(atPath: $0.path) }
    }

    /// Opens Terminal on the program's own sign-in, and puts the program on this Mac first if it is missing.
    /// The browser does the rest. Gibbon only asks "signed in yet?"; it never sees a password or a token.
    @MainActor func signIn() {
        if isApp {
            // Without the server there is nothing for the app to talk to.
            MCP.turnOn()
            // The sheet with the MCP already showed it how.
            if self == .agent { return }
            do { try introduce() } catch { NSAlert(error: error).runModal() }
            return
        }
        guard self != .other else { return }
        let install = self == .claude ? "curl -fsSL https://claude.ai/install.sh | bash" : "curl -fsSL https://chatgpt.com/codex/install.sh | sh"
        let steps = self == .claude ? "auth login" : "login"
        terminal(
            "Sign in to \(name)",
            """
            export PATH="$HOME/.local/bin:/opt/homebrew/bin:/usr/local/bin:$PATH"
            if ! command -v \(program) >/dev/null; then echo 'Getting \(self == .claude ? "Claude Code" : "Codex") from its maker first. This happens once.'; \(install); hash -r; fi
            \(program) \(steps)
            """)
    }

    @MainActor private func terminal(_ title: String, _ steps: String) {
        let file = FileManager.default.temporaryDirectory.appendingPathComponent(title + ".command")
        try? "#!/bin/zsh\nclear\n\(steps)\necho; echo 'All done here. Gibbon is already on it, so you can close this window.'\n".write(
            to: file, atomically: true, encoding: .utf8)
        try? FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: file.path)
        NSWorkspace.shared.open(file)
    }

    func isSignedIn() async -> Bool {
        if isApp { return await Desk.shared.hasMet(self) }
        guard let url else { return false }
        if self == .other { return true }
        let arguments = self == .claude ? ["auth", "status"] : ["login", "status"]
        guard let result = try? await Shell.run(url, arguments, in: FileManager.default.temporaryDirectory, timeout: 20) else { return false }
        if self == .claude, let json = try? JSONSerialization.jsonObject(with: result.output) as? [String: Any], let yes = json["loggedIn"] as? Bool {
            return yes
        }
        return result.status == 0
    }

    /// Whether the program can already reach Sloosh. It signs in to Sloosh by itself; Gibbon only asks it.
    func hasSloosh() async -> Bool {
        // A chat has its own connectors, and says so itself if Sloosh is not one of them.
        if self == .other || isApp { return true }
        guard let url, let result = try? await Shell.run(url, ["mcp", "list"], in: FileManager.default.temporaryDirectory, timeout: 60) else {
            return false
        }
        return String(decoding: result.output, as: UTF8.self).split(separator: "\n").contains {
            let line = $0.lowercased()
            return line.contains("sloosh") && !line.contains("needs auth") && !line.contains("fail") && !line.contains("not logged")
                && !line.contains("disabled")
        }
    }

    @MainActor func connectSloosh() {
        guard self != .other else { return }
        guard let url else { return signIn() }
        let steps =
            self == .claude
            ? "'\(url.path)' mcp add --scope user --transport http sloosh \(Sloosh.address)\n'\(url.path)' mcp login sloosh"
            : "'\(url.path)' mcp add sloosh --url \(Sloosh.address)\n'\(url.path)' mcp login sloosh"
        terminal("Connect Sloosh to \(name)", steps)
    }

    static var preferred: Engine {
        get { UserDefaults.standard.string(forKey: Brand.Key.engine).flatMap(Engine.init) ?? .claudeApp }
        set { UserDefaults.standard.set(newValue.rawValue, forKey: Brand.Key.engine) }
    }
}

nonisolated struct CutError: LocalizedError {
    let errorDescription: String?
    init(_ text: String) { errorDescription = text }
}

nonisolated enum Harness {
    enum Tools: Sendable { case none, sloosh }
    /// For tests: a folder of ready answers. Each question is written there as text, and its answer is read from beside it.
    nonisolated(unsafe) static var answers: URL?

    /// One question, one JSON object. `name` is only for tests and for reading back what was asked.
    static func ask(_ engine: Engine, _ name: String, prompt: String, schema: String, folder: URL, tools: Tools = .none) async throws -> [String: Any]
    {
        if answers == nil, engine.isApp {
            let answer = try await Desk.shared.ask(engine, name, prompt: prompt, schema: schema, folder: folder)
            return try JSONSerialization.jsonObject(with: answer) as? [String: Any] ?? [:]
        }
        guard let answers else { return try await plan(engine, prompt: prompt, schema: schema, folder: folder, tools: tools) }
        try Data((prompt + "\n\nReply with one JSON object that matches this schema:\n" + schema).utf8).write(
            to: answers.appendingPathComponent(name + ".txt"))
        let file = answers.appendingPathComponent(name + ".json")
        let began = Date()
        while Date().timeIntervalSince(began) < 3600 {
            if let data = try? Data(contentsOf: file), let made = try? JSONSerialization.jsonObject(with: data) as? [String: Any] { return made }
            try await Task.sleep(for: .milliseconds(400))
        }
        throw CutError("No answer for \(name).")
    }

    /// Asks for one JSON object. `folder` holds the pictures the model may open. Claude can read nothing else.
    /// Codex runs read-only, which stops it changing files but not reading them.
    static func plan(_ engine: Engine, prompt: String, schema: String, folder: URL, tools: Tools = .none) async throws -> [String: Any] {
        guard let program = engine.url else { throw CutError("\(engine.name) is not installed on this Mac.") }
        let result: Shell.Result
        let text: Data
        switch engine {
        case .claudeApp, .chatgptApp, .agent: throw CutError("\(engine.name) answers in its own window.")
        case .claude:
            var arguments = [
                "-p", "--output-format", "json", "--json-schema", schema, "--tools", tools == .sloosh ? "" : "Read", "--no-session-persistence",
                "--disable-slash-commands", "--setting-sources", "", "--model", model, "--effort", "medium",
            ]
            var allowed = ["Read(./**)"]
            if tools == .sloosh {
                // Either way of having Sloosh works: added in Claude Code, or as a connector on the person's Claude account. Only these four tools are open.
                allowed = Sloosh.tools.flatMap { ["mcp__sloosh__\($0)", "mcp__claude_ai_Sloosh__\($0)"] }
                arguments += ["--mcp-config", #"{"mcpServers":{"sloosh":{"type":"http","url":"\#(Sloosh.address)"}}}"#]
            } else if studiesReferences {
                allowed.append("mcp__claude_ai_Refs_Video")
            } else {
                arguments.append("--strict-mcp-config")
            }
            arguments += ["--allowedTools"] + allowed
            result = try await Shell.run(program, arguments, input: prompt, in: folder, timeout: tools == .sloosh ? 1500 : 600)
            guard let reply = try? JSONSerialization.jsonObject(with: result.output) as? [String: Any] else { throw trouble(engine, result) }
            if let made = reply["structured_output"] as? [String: Any] { return made }
            if reply["is_error"] as? Bool == true {
                throw CutError("\(engine.name) stopped: \((reply["result"] as? String ?? "no reason given").prefix(220))")
            }
            text = Data((reply["result"] as? String ?? "").utf8)
        case .codex:
            let answer = folder.appendingPathComponent("answer-\(UUID().uuidString.prefix(6)).txt")
            defer { try? FileManager.default.removeItem(at: answer) }
            let extra = tools == .sloosh ? ["-c", "mcp_servers.sloosh.url=\"\(Sloosh.address)\""] : []
            let pictures = ((try? FileManager.default.contentsOfDirectory(atPath: folder.path)) ?? []).filter { $0.hasSuffix(".jpg") }.flatMap {
                ["-i", $0]
            }
            result = try await Shell.run(
                program, ["exec", "--skip-git-repo-check", "-s", "read-only", "-o", answer.path] + extra + pictures + ["-"],
                input: prompt + "\n\nReply with the JSON object only. It must match this schema:\n" + schema, in: folder,
                timeout: tools == .sloosh ? 1500 : 600)
            text = (try? Data(contentsOf: answer)) ?? result.output
        case .other:
            // The person's own command, run in the folder that holds the pictures. It gets the question on standard input.
            let pictures = ((try? FileManager.default.contentsOfDirectory(atPath: folder.path)) ?? []).filter { $0.hasSuffix(".jpg") }.sorted()
                .joined(separator: ", ")
            result = try await Shell.run(
                program, ["-lc", Engine.command],
                input: prompt
                    + "\n\nThe pictures are in the folder you are running in: \(pictures).\nReply with the JSON object only. It must match this schema:\n"
                    + schema, in: folder, timeout: tools == .sloosh ? 1500 : 900)
            text = result.output
        }
        let string = String(decoding: text, as: UTF8.self)
        guard let a = string.firstIndex(of: "{"), let b = string.lastIndex(of: "}"),
            let made = try? JSONSerialization.jsonObject(with: Data(string[a...b].utf8)) as? [String: Any]
        else { throw trouble(engine, result) }
        return made
    }

    static var model: String { UserDefaults.standard.string(forKey: Brand.Key.model) ?? "opus" }
    /// Off by default: it needs the person's own Refs Video connector and makes planning slower.
    static var studiesReferences: Bool { UserDefaults.standard.bool(forKey: Brand.Key.references) }

    private static func trouble(_ engine: Engine, _ result: Shell.Result) -> CutError {
        if result.timedOut { return CutError("\(engine.name) did not answer in time. Try again, or pick a shorter length.") }
        let said = (result.errors + String(decoding: result.output.prefix(400), as: UTF8.self)).trimmingCharacters(in: .whitespacesAndNewlines)
        return CutError(said.isEmpty ? "\(engine.name) said nothing. Try again." : "\(engine.name) could not finish: \(said.prefix(220))")
    }
}
