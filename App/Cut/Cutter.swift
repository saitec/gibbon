//  Cutter.swift
//  A take goes in, a finished film comes out. Every step says in plain words what it is doing.

import AVFoundation
import AppKit
import Observation

nonisolated enum EditKind: String, CaseIterable, Identifiable, Sendable {
    /// Quick never leaves this Mac. Agentic is drawn by the person's own agent. Immersive adds pictures and clips from Sloosh.
    case quick, agentic, immersive
    var id: Self { self }
    var name: String {
        switch self {
        case .quick: "Quick Edit"
        case .agentic: "Motion Video"
        case .immersive: "Immersive Video"
        }
    }
    var line: String {
        switch self {
        case .quick: "Cuts the silences, the ums and the retakes. Done in a minute."
        case .agentic: "Claude or ChatGPT turns it into a motion film."
        case .immersive: "Builds a 3D world around what you said."
        }
    }
    var icon: String {
        switch self {
        case .quick: "scissors"
        case .agentic: "wand.and.stars"
        case .immersive: "globe.europe.africa.fill"
        }
    }
}

/// The video models Gibbon asks Sloosh for. The price is what Sloosh quoted for five seconds at 720p in December 2026.
nonisolated enum ClipModel: String, CaseIterable, Identifiable, Sendable {
    case muse = "muse-video-2"
    case seedance = "seedance-2.6"
    case seedanceFlash = "seedance-2.5-flash"
    case kling = "kling-4.0-flash"
    var id: Self { self }
    var name: String {
        switch self {
        case .muse: "Muse Video 2"
        case .seedance: "Seedance 2.6"
        case .seedanceFlash: "Seedance 2.5 Flash"
        case .kling: "Kling 4 Flash"
        }
    }
    var perSecond: Double {
        switch self {
        case .muse: 1.2
        case .seedance: 3.8
        case .seedanceFlash: 2.3
        case .kling: 1.4
        }
    }
}

nonisolated struct SlooshNeeded: LocalizedError {
    let engine: Engine
    var errorDescription: String? { "\(engine.name) is not connected to Sloosh yet. Connect it once, then try again." }
}
nonisolated struct SignInNeeded: LocalizedError {
    let engine: Engine
    var errorDescription: String? { "\(engine.name) is not signed in on this Mac." }
}

@MainActor @Observable
final class Cutter {
    enum Stage: Equatable {
        case choosing
        case working(String, Double?)
        case done(URL)
        case failed(String)
        case needsSignIn(Engine)
        case signingIn(Engine)
        case needsSloosh(Engine)
        case connecting(Engine)
    }
    /// A small early picture of one scene, shown while the rest is still being made.
    struct Draft: Identifiable {
        let id: String
        var picture: CGImage
    }

    private(set) var stage: Stage = .choosing
    var note = ""
    private(set) var drafts: [Draft] = []
    /// What went to the agent, in words for the person who pressed the button.
    var sent: [String] = []
    private(set) var began = Date()
    let take: Take
    var errand = Errand.make
    /// The folder with the finished files, once a version is approved.
    var delivered: URL?
    /// An edit has been picked, so the templates are showing.
    var picked = false
    var kind: EditKind = .quick {
        didSet {
            guard let template, template.kind != kind else { return }
            self.template = nil
            look = nil
            style = nil
        }
    }
    /// Choosing one sets the look, the style and the depth. Changing any of those by hand afterwards wins.
    var template: Template? {
        didSet {
            guard let template, template != oldValue else { return }
            look = template.look
            style = EditStyle.named(template.style)
            if let depth = template.depth { self.depth = depth }
        }
    }
    /// Who directs. The window sets it, and so does a chat that asks for a film.
    var engine = Engine.preferred
    var style: EditStyle?
    var skills: [SkillFile] = []
    var depth: Depth = .mix
    var clips: ClipModel = .muse
    /// What the model is told it may spend. Sloosh's own daily limit is what holds.
    var credits = 40
    var slooshNote = ""
    /// Set by the desk: a question is lying there and no chat has come for it.
    var waitsForChat = false
    var look: String?
    /// How the words are set. Without one, the look brings its own.
    var caption: String?
    /// What plays underneath. Without one, the look brings its own.
    var bed: Bed?
    var shape: FilmShape = .wide
    var wish = ""
    /// The template's words, then the person's own. Theirs come last because they win.
    var asked: String { [template?.brief ?? "", wish].filter { !$0.isEmpty }.joined(separator: "\n") }
    /// Put the film online when it is done. Only means something once links are set up.
    var wantsLink = true
    /// For films an agent makes.
    var seconds = 45
    /// For Quick: 0 keeps everything worth hearing.
    var quickSeconds = 0
    var pixels: CGFloat = 1920
    var secondLook = true
    /// Writes the brief, schema and stills, then stops. For trying a model by hand.
    var briefOnly = false
    /// For tests and for changing only the look: a plan made earlier.
    var plan: [String: Any]?
    /// Called when a job ends on its own, so a window that was closed can come back.
    @ObservationIgnored var ended: () -> Void = {}
    private var job: Task<Void, Never>?
    private var turn = 0

    init(take: Take) { self.take = take }

    /// Two jobs would write into the same folder, so a new one waits for the old one to be gone.
    /// Only the newest may say how it ended.
    func start() {
        let before = job
        before?.cancel()
        turn += 1
        let mine = turn
        stage = .working("Getting ready", nil)
        drafts = []
        sent = []
        slooshNote = ""
        note = ""
        began = Date()
        job = Task {
            await before?.value
            let end: Stage
            do {
                try Task.checkCancellation()
                end = .done(try await make())
            } catch is CancellationError { end = .choosing } catch let need as SlooshNeeded { end = .needsSloosh(need.engine) } catch let need
                as SignInNeeded
            { end = .needsSignIn(need.engine) } catch { end = Task.isCancelled ? .choosing : .failed(error.localizedDescription) }
            if mine == turn {
                stage = end
                if end != .choosing { ended() }
            }
        }
    }

    /// Opens the agent's own sign-in, then watches for it to finish and goes straight on. Nobody has to come back and press anything.
    func signIn(_ engine: Engine) {
        Engine.preferred = engine
        self.engine = engine
        engine.signIn()
        wait(.signingIn(engine), back: .needsSignIn(engine)) { await engine.isSignedIn() }
    }
    func connectSloosh(_ engine: Engine) {
        engine.connectSloosh()
        wait(.connecting(engine), back: .needsSloosh(engine)) { await engine.hasSloosh() }
    }
    private func wait(_ now: Stage, back: Stage, until ready: @escaping () async -> Bool) {
        job?.cancel()
        turn += 1
        let mine = turn
        stage = now
        job = Task {
            for _ in 0..<300 {
                try? await Task.sleep(for: .seconds(2))
                if Task.isCancelled || mine != turn { return }
                if await ready() {
                    if mine == turn, !Task.isCancelled {
                        start()
                        ended()
                    }
                    return
                }
            }
            if mine == turn { stage = back }
        }
    }

    #if DEBUG
        func pose(_ stage: Stage, picked: Bool = true, drafts: [Draft] = [], sent: [String] = []) {
            self.stage = stage
            self.picked = picked
            self.drafts = drafts
            self.sent = sent
        }
    #endif
    /// The next take starts with the last choices.
    func remember() {
        UserDefaults.standard.set(
            [
                "kind": kind.rawValue, "look": look ?? "", "style": style?.id ?? "", "skills": skills.map(\.name), "depth": depth.rawValue,
                "clips": clips.rawValue, "credits": credits, "shape": shape.rawValue, "quickSeconds": quickSeconds,
                "template": template?.id ?? "", "caption": caption ?? "", "bed": bed?.rawValue ?? "", "link": wantsLink,
            ] as [String: Any], forKey: Brand.Key.choices)
    }
    func recall() {
        guard let saved = UserDefaults.standard.dictionary(forKey: Brand.Key.choices) else { return }
        func text(_ key: String) -> String { saved[key] as? String ?? "" }
        kind = EditKind(rawValue: text("kind")) ?? .quick
        if let kept = Template.named(text("template")), kept.kind == kind { template = kept }
        wantsLink = saved["link"] as? Bool ?? true
        look = Look.all.first { $0.id == text("look") }?.id
        style = EditStyle.named(text("style"))
        caption = Caption.named(text("caption"))?.id
        bed = Bed(rawValue: text("bed"))
        depth = Depth(rawValue: text("depth")) ?? .mix
        clips = ClipModel(rawValue: text("clips")) ?? .muse
        credits = saved["credits"] as? Int ?? 40
        shape = FilmShape(rawValue: text("shape")) ?? .wide
        quickSeconds = saved["quickSeconds"] as? Int ?? 0
        let names = saved["skills"] as? [String] ?? []
        skills = SkillStore.all().filter { names.contains($0.name) }
    }
    func say(_ text: String, _ value: Double? = nil) { if !Task.isCancelled { stage = .working(text, value) } }
    func cancel() {
        job?.cancel()
        turn += 1
        chooseAgain()
    }
    /// After a change to a finished film there is nothing to choose: the last version is still there, with every note.
    func chooseAgain() {
        stage = .choosing
        if errand != .make { Home.shared.making = false }
    }
    func pick(_ kind: EditKind) {
        self.kind = kind
        if kind == .immersive, depth == .ready { depth = .mix }
        if template == nil, look == nil, style == nil, skills.isEmpty { template = (kind == .agentic ? Template.starters : Template.of(kind)).first }
        picked = true
    }

    func make() async throws -> URL {
        switch errand {
        case .make: break
        case .revise(let film): return try await revise(film)
        case .deliver(let film, let version, let to, let title): return try await deliver(film, version: version, to: to, title: title)
        }
        if kind == .quick, plan == nil { return try await quick() }
        let engine = engine
        if Harness.answers == nil, plan == nil, !briefOnly {
            guard engine.url != nil || engine.isApp else { throw SignInNeeded(engine: engine) }
            if !engine.isApp { say("Checking your \(engine.name) sign-in") }
            guard await engine.isSignedIn() else { throw SignInNeeded(engine: engine) }
            if kind == .immersive {
                say("Checking Sloosh")
                guard await engine.hasSloosh() else { throw SlooshNeeded(engine: engine) }
            }
        }
        return try await film(engine)
    }

    /// No account and no internet: rules on this Mac do the cutting.
    private func quick() async throws -> URL {
        say("Listening to what you said")
        let duration = try await take.duration()
        var words: [RecordingTranscriptWord] = []
        var deaf = false
        do { words = try await take.words() } catch { deaf = true }
        try Task.checkCancellation()
        let quiet = words.count <= 3
        say(quiet ? "Tidying up" : "Swinging past the ums")
        let presses = (take.session.loadPointerCapture()?.presses ?? []).filter { $0.phase == .down }.map {
            QuickCut.Press(time: $0.time, x: $0.x, y: $0.y)
        }
        // Nobody talking is fine. The whole take gets the look and the close-ups, without captions.
        if quiet { words = QuickCut.silence(duration, presses) }
        var film = QuickCut.film(
            words: words, presses: presses, camera: take.isCamera, face: take.camera != nil, look: look, shape: shape.rawValue,
            seconds: quiet ? 0 : Double(quickSeconds), talking: !quiet)
        film["say"] = caption
        film["bed"] = bed?.rawValue
        let stagehand = FilmStage(take: take)
        defer { stagehand.close() }
        let layout = try await stagehand.open(film: film, words: words, pixels: pixels)
        try await sketch(stagehand, layout)
        let url = try await draw(film, layout, words: words, stage: stagehand)
        let saved = duration - layout.duration
        if quiet {
            note = deaf ? "I couldn't make out any words, so this one has no captions." : "Nobody talks in this one, so there are no captions."
        } else if saved > 2 { note = "Gibbon took out \(Int(saved.rounded())) seconds\(quickSeconds == 0 ? " of ums, restarts and silence" : "")." }
        return url
    }

    private func film(_ engine: Engine) async throws -> URL {
        say("Listening to what you said")
        let words = try await take.words()
        let duration = try await take.duration()
        guard words.count > 3 else { throw CutError("Nobody talks in this one, and \(kind.name) needs something to go on. Quick Edit works fine without words.") }
        say("Watching the recording")
        _ = try await take.contactSheet(duration: duration)
        // Everything the agent needs goes along by itself. The recording and its sound stay here.
        sent = ["your words", "12 stills"] + (style.map { ["the \($0.name) style"] } ?? []) + skills.map(\.name)
        let stagehand = FilmStage(take: take)
        defer { stagehand.close() }

        var film: [String: Any]
        if var ready = plan.map({ Plan.checked($0, keepingCode: true) }) {
            if let look { ready["template"] = look }
            ready["aspect"] = shape.rawValue
            if let caption { ready["say"] = caption }
            if let bed { ready["bed"] = bed.rawValue }
            film = ready
        } else if depth != .ready || kind == .immersive, !briefOnly {
            film = try await compose(engine, words: words, duration: duration, stage: stagehand)
        } else {
            let guide = Director.style(style, skills: skills, folder: take.workFolder)
            let schema = Schema.film(made: false, media: false)
            let brief =
                Director.filmBrief(take: take, words: words, duration: duration, look: look, shape: shape, seconds: seconds, wish: asked)
                + (guide.isEmpty ? "" : "\n\n" + guide)
            if briefOnly {
                try Data((brief + "\n\nSCHEMA\n" + schema).utf8).write(to: take.workFolder.appendingPathComponent("brief.txt"))
                return take.workFolder
            }
            say("\(engine.name) is choosing the story")
            film = tidy(try await Harness.ask(engine, "plan", prompt: brief, schema: schema, folder: take.workFolder))
            var layout = try await stagehand.open(film: film, words: words, pixels: 1280)
            try await sketch(stagehand, layout)
            for round in 0..<2 where !layout.problems.isEmpty || (secondLook && round == 0) {
                say(round == 0 ? "\(engine.name) is looking at the first cut" : "Fixing the last details")
                try await sheet(stagehand, layout)
                let draft = String(decoding: try JSONSerialization.data(withJSONObject: film, options: .sortedKeys), as: UTF8.self)
                let better = tidy(
                    try await Harness.ask(
                        engine, "plan-\(round + 2)", prompt: Director.repairBrief(plan: draft, problems: layout.problems, original: brief),
                        schema: schema, folder: take.workFolder))
                let next = try await stagehand.open(film: better, words: words, pixels: 1280)
                guard next.problems.count <= layout.problems.count else { break }
                film = better
                layout = next
                try await sketch(stagehand, layout)
            }
        }
        let layout = try await stagehand.open(film: film, words: words, pixels: pixels)
        note = ([slooshNote] + layout.problems).filter { !$0.isEmpty }.joined(separator: " ")
        if briefOnly {
            try await sheet(stagehand, layout)
            return take.workFolder
        }
        try await sketch(stagehand, layout)
        let url = try await draw(film, layout, words: words, stage: stagehand)
        // A skill's card shows the last film made with it, because words alone say little about a style.
        for skill in skills where !skill.isVideo { try? Sheet.stills(drafts.map(\.picture), into: skill.folder.appendingPathComponent("preview")) }
        return url
    }

    /// `over` is the film this one is the next version of. Without it, this is a new film.
    func draw(_ film: [String: Any], _ layout: FilmLayout, words: [RecordingTranscriptWord], stage stagehand: FilmStage, to over: URL? = nil) async throws -> URL {
        try JSONSerialization.data(withJSONObject: film, options: [.prettyPrinted, .sortedKeys]).write(
            to: take.workFolder.appendingPathComponent("film.json"))
        plan = kind == .quick ? nil : film
        let url = over ?? take.workFolder.appendingPathComponent(
            "\(kind.rawValue)-\(film["template"] as? String ?? "film")-\(shape.name.lowercased())\(pixels > 1920 ? "-4k" : "").mp4")
        try await render(film, layout, words: words, stage: stagehand, to: url)
        // Without its cuts a film can still be watched, so this never costs anyone the film.
        if over == nil { do { try Review.again(url, Review.fresh(film, at: url), layout, words) } catch { NSLog("Gibbon could not keep the cuts: \(error.localizedDescription)") } }
        return url
    }
    func render(_ film: [String: Any], _ layout: FilmLayout, words: [RecordingTranscriptWord], stage stagehand: FilmStage, to url: URL) async throws {
        say("Drawing every frame", 0)
        var stages = [stagehand]
        // Two gigabytes and most of a core for each page. More than eight only get in each other's way.
        let mac = ProcessInfo.processInfo
        let extra = max(1, min(8, mac.activeProcessorCount - 2, Int(mac.physicalMemory >> 31))) - 1
        defer { stages.dropFirst().forEach { $0.close() } }
        // On a busy Mac, pages open slowly. Better to start drawing with a few than to sit at 0%.
        let began = Date()
        // The graphics chip draws the whole film by itself. More pages would only sit there.
        for _ in 0..<(Chip.can(layout) ? 0 : extra) where Date().timeIntervalSince(began) < 6 {
            let more = FilmStage(take: take)
            stages.append(more)
            _ = try await more.open(film: film, words: words, pixels: pixels)
        }
        try await FilmMaker.render(stages: stages, layout: layout, take: take, to: url) { self.say("Drawing every frame", $0) }
    }

    func tidy(_ film: [String: Any]) -> [String: Any] {
        var film = film
        if let style, film["pace"] == nil { film["pace"] = style.pace }
        film["aspect"] = shape.rawValue
        film["limit"] = Int(Double(seconds) * 1.35)
        if let look { film["template"] = look }
        if let caption { film["say"] = caption }
        if let bed { film["bed"] = bed.rawValue }
        return Plan.checked(film)
    }

    // MARK: Early pictures

    func show(_ id: String, _ picture: CGImage) {
        let small = picture.small(420)
        if let at = drafts.firstIndex(where: { $0.id == id }) { drafts[at].picture = small } else { drafts.append(Draft(id: id, picture: small)) }
    }
    /// One still from each scene, at most twelve, spread over the film.
    func sketch(_ stagehand: FilmStage, _ layout: FilmLayout) async throws {
        let count = layout.scenes.count
        let step = max(1, Int((Double(count) / 12).rounded(.up)))
        var fresh: [Draft] = []
        for index in stride(from: 0, to: count, by: step) {
            let scene = layout.scenes[index]
            fresh.append(Draft(id: "scene-\(index)", picture: try await stagehand.picture(at: scene.at + scene.length * 0.72).small(420)))
        }
        drafts = fresh
    }

    /// One still a scene, and three for the scenes in `close`.
    func sheet(_ stagehand: FilmStage, _ layout: FilmLayout, close: Set<Int> = []) async throws {
        var pictures: [(String, CGImage)] = []
        for (index, scene) in layout.scenes.enumerated() {
            for part in close.contains(index) ? [0.18, 0.55, 0.93] : [0.72] {
                pictures.append(
                    (
                        "\(index) \(scene.kind)" + (close.contains(index) ? String(format: " at %.1f s", scene.length * part) : ""),
                        try await stagehand.picture(at: scene.at + scene.length * part)
                    ))
            }
        }
        let tall = shape == .tall
        try Sheet.write(
            pictures, columns: tall ? 6 : 4, cell: tall ? CGSize(width: 300, height: 540) : CGSize(width: 480, height: 296),
            to: take.workFolder.appendingPathComponent("draft.jpg"))
    }
}

extension CGImage {
    /// The same picture with its long side at `side` pixels.
    nonisolated func small(_ side: CGFloat) -> CGImage {
        let scale = min(1, side / CGFloat(max(width, height)))
        let size = CGSize(width: CGFloat(width) * scale, height: CGFloat(height) * scale)
        guard
            let context = CGContext(
                data: nil, width: Int(size.width), height: Int(size.height), bitsPerComponent: 8, bytesPerRow: 0,
                space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)
        else { return self }
        context.interpolationQuality = .high
        context.draw(self, in: CGRect(origin: .zero, size: size))
        return context.makeImage() ?? self
    }
}
