//  Compose.swift
//  Agentic and Immersive films: a plan first, then each new scene written on its own, tried, looked at and fixed.

import AppKit

nonisolated enum SceneCode {
    /// Models wrap code in fences or keep habits from the open web. The page is sealed either way; this only gives a clear reason to rewrite.
    static func clean(_ text: String) -> String {
        var code = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if code.hasPrefix("```") {
            code = code.split(separator: "\n", omittingEmptySubsequences: false).dropFirst().joined(separator: "\n")
            if let end = code.range(of: "```", options: .backwards) { code = String(code[..<end.lowerBound]) }
        }
        return code
    }
    static func faults(_ code: String) -> [String] {
        let banned = [
            (#"(?m)^\s*import\b|\bimport\s*\("#, "import"), (#"\bfetch\s*\(|XMLHttpRequest|WebSocket|EventSource|sendBeacon"#, "the network"),
            (#"\beval\s*\(|new\s+Function"#, "eval"),
            (#"setTimeout|setInterval|requestAnimationFrame|Date\.now|new\s+Date|performance\.now"#, "a clock"),
            (#"\bwindow\s*\.|globalThis|document\s*\.\s*(cookie|body|location)"#, "the page outside its scene"),
        ]
        var out = banned.filter { code.range(of: $0.0, options: .regularExpression) != nil }.map { "it uses \($0.1), which scenes do not have" }
        if !code.contains("export default") { out.append("it has no \"export default\" function") }
        if code.utf8.count > 60_000 { out.append("it is far too long") }
        return out
    }
}

extension Cutter {
    /// Plan, generate, write, look, fix. The model thinks on the person's own plan; every frame is drawn on this Mac.
    func compose(_ engine: Engine, words: [RecordingTranscriptWord], duration: Double, stage stagehand: FilmStage) async throws -> [String: Any] {
        let folder = take.workFolder
        let generated = kind == .immersive
        let guide = Director.style(style, skills: skills, folder: folder)
        let brief =
            Director.filmBrief(take: take, words: words, duration: duration, look: look, shape: shape, seconds: seconds, wish: asked)
            + Director.madeRules(depth: depth, media: generated, credits: credits, shape: shape, clips: clips) + (guide.isEmpty ? "" : "\n\n" + guide)
        let schema = Schema.film(made: true, media: generated)
        say("\(engine.name) is choosing the story")
        var film = tidy(try await Harness.ask(engine, "plan", prompt: brief, schema: schema, folder: folder))
        var layout = try await stagehand.open(film: film, words: words, pixels: 1280)
        // Sloosh has not been asked yet, so a missing picture is not a fault of the plan.
        func faults(_ layout: FilmLayout) -> [String] { layout.problems.filter { !generated || !$0.hasSuffix("its picture does not show.") } }
        if !faults(layout).isEmpty {
            say("Fixing the story")
            let draft = String(decoding: try JSONSerialization.data(withJSONObject: film, options: .sortedKeys), as: UTF8.self)
            let better = tidy(
                try await Harness.ask(
                    engine, "plan-2",
                    prompt: brief + "\n\nYou already made this plan:\n<draft>\(draft)</draft>\nIt has these faults, and all of them must go:\n- "
                        + faults(layout).joined(separator: "\n- ") + "\nReturn the whole corrected film.", schema: schema, folder: folder))
            let next = try await stagehand.open(film: better, words: words, pixels: 1280)
            if faults(next).count <= faults(layout).count {
                film = better
                layout = next
            }
        }

        try await sketch(stagehand, layout)

        var media: [String: MadeMedia] = [:]
        if generated, let shots = film["shots"] as? [[String: Any]], !shots.isEmpty {
            media = try await generate(engine, shots: shots, folder: folder)
            film["media"] = media.mapValues(\.plain)
            film["shots"] = nil
        }

        var scenes = film["scenes"] as? [[String: Any]] ?? []
        let made = scenes.indices.filter { scenes[$0]["kind"] as? String == "made" }
        guard !made.isEmpty else { return film }
        layout = try await stagehand.open(film: film, words: words, pixels: 1280)
        let briefs = Dictionary(
            uniqueKeysWithValues: made.map {
                ($0, Director.sceneBrief(kit: Director.kit, film: film, index: $0, layout: layout, style: guide, media: media, shape: shape))
            })
        say("\(engine.name) is drawing \(made.count) new scenes", 0)
        let first = try await write(engine, made.map { ($0, "scene-\($0)", briefs[$0]!) }, folder: folder) { index, code, value in
            self.say("\(engine.name) is drawing \(made.count) new scenes", value)
            await self.peek(index, code, of: film, words: words)
        }
        for (index, code) in first { scenes[index]["code"] = code }
        film["scenes"] = scenes

        for round in 0..<(secondLook ? 2 : 1) {
            (film, layout) = try await openSafely(film, words: words, stage: stagehand)
            scenes = film["scenes"] as? [[String: Any]] ?? []
            var notes: [Int: [String]] = [:]
            var patched = scenes
            var touched: Set<Int> = []
            for index in made {
                let faults = layout.faults(of: index) + SceneCode.faults(scenes[index]["code"] as? String ?? "")
                if !faults.isEmpty { notes[index] = faults }
            }
            if round == 0, secondLook {
                say("\(engine.name) is looking at the first cut")
                try await sheet(stagehand, layout, close: Set(made))
                let verdict = try await Harness.ask(
                    engine, "critic",
                    prompt: Director.criticBrief(
                        film: film, made: made,
                        problems: notes.sorted { $0.key < $1.key }.flatMap { pair in pair.value.map { "Scene \(pair.key): \($0)" } }),
                    schema: Director.criticSchema, folder: folder)
                for item in verdict["scenes"] as? [[String: Any]] ?? [] {
                    guard let index = (item["scene"] as? NSNumber)?.intValue, scenes.indices.contains(index), item["weak"] as? Bool == true else {
                        continue
                    }
                    if !made.contains(index) {
                        for (key, value) in item["fix"] as? [String: Any] ?? [:]
                        where ["text", "crop", "focus", "zoom"].contains(key) && scenes[index]["kind"] as? String != "end" {
                            patched[index][key] = value
                            touched.insert(index)
                        }
                        continue
                    }
                    guard let note = item["note"] as? String else { continue }
                    notes[index, default: []].append(note)
                }
            }
            if notes.isEmpty, touched.isEmpty { break }
            say(round == 0 ? "Redrawing \(notes.count) \(notes.count == 1 ? "scene" : "scenes")" : "Fixing the last details", 0)
            let jobs = notes.sorted { $0.key < $1.key }.map { index, faults in
                (
                    index, "scene-\(index)-\(round + 2)",
                    briefs[index]!
                        + "\n\nYou already wrote this:\n<draft>\n\(scenes[index]["code"] as? String ?? "")\n</draft>\n\(round == 0 ? "draft.jpg shows it on film, with its neighbours.\n" : "")Change this:\n- \(faults.joined(separator: "\n- "))\nReturn the whole corrected module."
                )
            }
            let again = try await write(engine, jobs, folder: folder) { index, code, value in
                self.say(round == 0 ? "Redrawing \(jobs.count) \(jobs.count == 1 ? "scene" : "scenes")" : "Fixing the last details", value)
                await self.peek(index, code, of: film, words: words)
            }
            var next = film
            var tried = patched
            for (index, code) in again { tried[index]["code"] = code }
            next["scenes"] = tried
            let after: FilmLayout
            (next, after) = try await openSafely(next, words: words, stage: stagehand)
            // Keep whichever version of each scene has fewer faults. A tie goes to the newer one, since a critic asked for it.
            var best = next["scenes"] as? [[String: Any]] ?? tried
            for index in touched.union(notes.keys) where after.faults(of: index).count > layout.faults(of: index).count {
                best[index] = scenes[index]
            }
            film["scenes"] = best
            scenes = best
        }

        // A scene that still breaks becomes its line of text. A film always comes out.
        (film, layout) = try await openSafely(film, words: words, stage: stagehand)
        scenes = film["scenes"] as? [[String: Any]] ?? []
        for index in made where layout.broken.contains(index) { scenes[index]["code"] = nil }
        film["scenes"] = scenes
        return film
    }

    /// Written scenes the person wants changed, and new ones. A scene that comes back broken keeps its old drawing.
    func redraw(_ engine: Engine, _ film: [String: Any], notes: [Int: String], words: [RecordingTranscriptWord], stage: FilmStage) async throws -> [String: Any] {
        let folder = take.workFolder
        var film = film
        let old = film["scenes"] as? [[String: Any]] ?? []
        let layout = try await stage.open(film: film, words: words, pixels: 1280)
        let guide = Director.style(style, skills: skills, folder: folder)
        var media: [String: MadeMedia] = [:]
        for (name, entry) in film["media"] as? [String: [String: Any]] ?? [:] {
            guard let file = entry["file"] as? String else { continue }
            media[name] = try? await MadeMedia.read(
                folder.appendingPathComponent("media/" + (file as NSString).lastPathComponent), type: entry["type"] as? String ?? "image", cutout: entry["cutout"] as? Bool ?? false)
        }
        let title = notes.count == 1 ? "Redrawing one cut" : "Redrawing \(notes.count) cuts"
        func jobs(_ faults: [Int: [String]], _ round: Int) -> [(Int, String, String)] {
            notes.keys.sorted().filter { round == 1 || faults[$0] != nil }.map { i in
                let scenes = film["scenes"] as? [[String: Any]] ?? []
                var brief = Director.sceneBrief(kit: Director.kit, film: film, index: i, layout: layout, style: guide, media: media, shape: shape)
                let asked = [notes[i] ?? ""].filter { !$0.isEmpty } + (faults[i] ?? [])
                if let code = scenes[i]["code"] as? String {
                    brief += "\n\nThis is how it is drawn now:\n<draft>\n\(code)\n</draft>\nThe person watched it and wants this changed, and the rest kept:\n- \(asked.joined(separator: "\n- "))\nReturn the whole module."
                } else if !asked.isEmpty { brief += "\n\nThe person asked for this:\n- " + asked.joined(separator: "\n- ") }
                return (i, "redraw-\(i)" + (round > 1 ? "-\(round)" : ""), brief)
            }
        }
        var faults: [Int: [String]] = [:]
        for round in 1...2 {
            say(title, 0)
            let made = try await write(engine, jobs(faults, round), folder: folder) { _, _, value in self.say(title, value) }
            var scenes = film["scenes"] as? [[String: Any]] ?? []
            for (i, code) in made { scenes[i]["code"] = code }
            film["scenes"] = scenes
            let after: FilmLayout
            (film, after) = try await openSafely(film, words: words, stage: stage)
            scenes = film["scenes"] as? [[String: Any]] ?? []
            faults = [:]
            for i in notes.keys {
                let wrong = after.faults(of: i) + SceneCode.faults(scenes[i]["code"] as? String ?? "")
                if !wrong.isEmpty { faults[i] = wrong }
            }
            if faults.isEmpty { return film }
            if round == 2 {
                for i in notes.keys where after.broken.contains(i) { scenes[i]["code"] = old[i]["code"] }
                film["scenes"] = scenes
            }
        }
        return film
    }

    /// Draws one new scene by itself, small, so the person sees it minutes before the film is done. A scene that fails here is dealt with later.
    private func peek(_ index: Int, _ code: String, of film: [String: Any], words: [RecordingTranscriptWord]) async {
        guard var scene = (film["scenes"] as? [[String: Any]])?[index] else { return }
        scene["code"] = code
        var one = film
        one["scenes"] = [scene]
        let stage = FilmStage(take: take)
        defer { stage.close() }
        guard let layout = try? await stage.open(film: one, words: words, pixels: 960), layout.broken.isEmpty, let first = layout.scenes.first,
            let picture = try? await stage.picture(at: first.length * 0.72)
        else { return }
        show("scene-\(index)", picture)
    }

    /// Opens the film. If a scene never finishes, that scene loses its code and the rest carry on.
    private func openSafely(_ film: [String: Any], words: [RecordingTranscriptWord], stage: FilmStage) async throws -> ([String: Any], FilmLayout) {
        var film = film
        while true {
            do { return (film, try await stage.open(film: film, words: words, pixels: 1280)) } catch let stuck as StuckScene {
                var scenes = film["scenes"] as? [[String: Any]] ?? []
                guard scenes.indices.contains(stuck.scene), scenes[stuck.scene]["code"] != nil else {
                    throw CutError("The film could not be laid out in time.")
                }
                scenes[stuck.scene]["code"] = "export default () => { throw Error('it never finished: there is an endless loop') }"
                film["scenes"] = scenes
            }
        }
    }

    private func write(_ engine: Engine, _ jobs: [(Int, String, String)], folder: URL, progress: (Int, String, Double) async -> Void) async throws
        -> [Int: String]
    {
        var out: [Int: String] = [:]
        var waiting = jobs[...]
        try await withThrowingTaskGroup(of: (Int, String).self) { group in
            func next() {
                guard let (index, name, brief) = waiting.popFirst() else { return }
                group.addTask {
                    (
                        index,
                        SceneCode.clean(
                            try await Harness.ask(engine, name, prompt: brief, schema: Director.sceneSchema, folder: folder)["code"] as? String ?? "")
                    )
                }
            }
            for _ in 0..<3 { next() }
            while let (index, code) = try await group.next() {
                out[index] = code
                next()
                await progress(index, code, Double(out.count) / Double(jobs.count))
            }
        }
        return out
    }

    private func generate(_ engine: Engine, shots: [[String: Any]], folder: URL) async throws -> [String: MadeMedia] {
        let shelf = folder.appendingPathComponent("media", isDirectory: true)
        try? FileManager.default.removeItem(at: shelf)
        try FileManager.default.createDirectory(at: shelf, withIntermediateDirectories: true)
        let shots = shots.filter { ($0["name"] as? String)?.range(of: "^[a-z0-9-]{1,24}$", options: .regularExpression) != nil }
        say("Sloosh is making \(shots.count) pictures and clips")
        let reply = try await Harness.ask(
            engine, "shots", prompt: Director.shotsBrief(shots: shots, credits: credits, shape: shape, clips: clips), schema: Director.shotsSchema,
            folder: folder, tools: .sloosh)
        var media: [String: MadeMedia] = [:]
        for item in reply["made"] as? [[String: Any]] ?? [] {
            guard let name = item["name"] as? String, let shot = shots.first(where: { $0["name"] as? String == name }),
                let url = item["url"] as? String
            else { continue }
            media[name] = try? await MadeMedia.fetch(
                url, name: name, type: shot["type"] as? String ?? "image", cutout: shot["cutout"] as? Bool ?? false, into: shelf)
        }
        let spent = (reply["credits"] as? NSNumber)?.doubleValue ?? 0
        let trouble = reply["problem"] as? String ?? ""
        guard !media.isEmpty else { throw CutError("Sloosh made nothing. \(trouble)") }
        slooshNote =
            "Sloosh made \(media.count) of \(shots.count) for \(spent.formatted(.number.precision(.fractionLength(0...1)))) credits."
            + (trouble.isEmpty ? "" : " " + trouble)
        var pictures: [(String, CGImage)] = []
        for (name, one) in media.sorted(by: { $0.key < $1.key }) {
            if let still = await one.still() {
                pictures.append((name, still))
                show("media-" + name, still)
            }
        }
        try Sheet.write(pictures, columns: 3, cell: CGSize(width: 560, height: 360), to: folder.appendingPathComponent("media.jpg"))
        return media
    }
}
