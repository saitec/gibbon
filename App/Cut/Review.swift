//  Review.swift
//  A finished film as a list of cuts, with every version, note and answer kept beside the take. There is no timeline: see docs/cuts.md.

import AVFoundation
import AppKit

nonisolated struct Review: Codable, Equatable, Sendable {
    /// One cut of one version. `ref` stays the same from version to version, so a change can be followed.
    struct Cut: Codable, Equatable, Identifiable, Sendable {
        let ref, kind: String
        let at, length: Double
        let say: [[Int]]
        /// When each word is heard, on the film's own clock.
        let heard: [Double]
        let text: String
        var id: String { ref }
        var end: Double { at + length }
    }
    struct Change: Codable, Equatable, Sendable {
        /// Where to look. Nothing means the whole film.
        var ref: String?
        var text: String
    }
    struct Version: Codable, Equatable, Identifiable, Sendable {
        let n: Int
        let made: Date
        let cuts: [Cut]
        let length: Double
        var changes: [Change] = []
        /// The version this one was made from.
        var from: Int?
        var id: Int { n }
        func cut(_ ref: String?) -> Cut? { cuts.first { $0.ref == ref } }
        func cut(at time: Double) -> Cut? { cuts.last { $0.at <= time + 0.001 } ?? cuts.first }
    }
    struct Reply: Codable, Equatable, Sendable {
        /// Empty is the person.
        var by = ""
        let text: String
        var made = Date()
    }
    struct Note: Codable, Equatable, Identifiable, Sendable {
        var id = UUID()
        let version: Int
        let ref: String
        /// Seconds into that version of the film.
        let at: Double
        let text: String
        /// Drawn on the picture. Each point is 0 to 1 of the frame, from the top left.
        var marks: [[CGPoint]] = []
        var replies: [Reply] = []
        /// The version that answered it. Nothing means it is still open.
        var answered: Int?
        var made = Date()
    }
    struct Option: Codable, Equatable, Sendable {
        let name: String
        /// Fields of the cut, as JSON.
        let set: String
    }
    struct Question: Codable, Equatable, Identifiable, Sendable {
        var id = UUID()
        let version: Int
        let ref: String
        let ask: String
        /// What the editor would do, and why.
        let lean: String
        let options: [Option]
        /// Which option is in the film now.
        let used: Int
    }
    /// A change that needs nobody. These wait until the next version is made.
    enum Move: Codable, Equatable, Sendable {
        case drop(String)
        case longer(String, Double)
        case tighter(String)
        case back(Int, Int)
        case pick(UUID, Int)
    }

    var versions: [Version] = []
    var notes: [Note] = []
    var questions: [Question] = []
    var moves: [Move] = []
    var approved: Int?

    var latest: Version? { versions.last }
    func version(_ n: Int?) -> Version? { versions.first { $0.n == n } }
    var open: [Note] { notes.filter { $0.answered == nil } }
    var waiting: Int { open.count + moves.count }
    func isOut(_ ref: String) -> Bool { moves.contains(.drop(ref)) }
    func held(_ ref: String) -> Double { moves.reduce(0) { if case .longer(ref, let s) = $1 { $0 + s } else { $0 } } }
    func isTighter(_ ref: String) -> Bool { moves.contains(.tighter(ref)) }
    func isBack(_ gone: Gone) -> Bool { moves.contains(.back(gone.first, gone.last)) }
    func picked(_ question: Question) -> Int? { moves.lazy.compactMap { if case .pick(question.id, let n) = $0 { n } else { nil } }.first }

    /// Pressing the same thing twice takes it back.
    mutating func toggle(_ move: Move) { if let at = moves.firstIndex(of: move) { moves.remove(at: at) } else { moves.append(move) } }
    mutating func hold(_ ref: String, _ seconds: Double) {
        let now = min(5, max(0, held(ref) + seconds))
        moves.removeAll { if case .longer(ref, _) = $0 { true } else { false } }
        if now > 0 { moves.append(.longer(ref, now)) }
    }
    mutating func pick(_ question: Question, _ n: Int) {
        moves.removeAll { if case .pick(question.id, _) = $0 { true } else { false } }
        if n != question.used { moves.append(.pick(question.id, n)) }
    }

    // MARK: What was left out

    struct Gone: Equatable, Identifiable, Sendable {
        let first, last: Int
        let text: String
        /// The cut it was said after. Nothing means before the first one.
        let after: String?
        var id: Int { first }
    }
    static func gone(_ cuts: [Cut], _ words: [RecordingTranscriptWord]) -> [Gone] {
        var home: [Int: String] = [:]
        for cut in cuts { for run in cut.say where run.count == 2 && run[0] <= run[1] { for i in run[0]...run[1] { home[i] = cut.ref } } }
        guard !home.isEmpty else { return [] }
        var out: [Gone] = []
        var from: Int?
        for i in 0...words.count {
            if i < words.count, home[i] == nil {
                from = from ?? i
            } else if let first = from {
                let text = words[first..<i].map(\.displayText).joined(separator: " ").trimmingCharacters(in: .whitespaces)
                if !text.isEmpty { out.append(Gone(first: first, last: i - 1, text: text, after: first > 0 ? home[first - 1] : nil)) }
                from = nil
            }
        }
        return out
    }

    // MARK: Making the changes

    /// Every scene gets a name of its own once, and keeps it.
    static func named(_ film: [String: Any]) -> [String: Any] {
        var film = film
        var scenes = film["scenes"] as? [[String: Any]] ?? []
        var next = (film["refs"] as? NSNumber)?.intValue ?? 0
        var seen = Set<String>()
        for i in scenes.indices {
            if let ref = scenes[i]["ref"] as? String, seen.insert(ref).inserted { continue }
            next += 1
            scenes[i]["ref"] = "c\(next)"
            seen.insert("c\(next)")
        }
        film["scenes"] = scenes
        film["refs"] = next
        return film
    }

    /// A breath longer than this can go without the speech sounding cut.
    static let breath = 0.42
    /// Seconds a cut would lose by taking its long breaths out.
    static func slack(_ say: [[Int]], _ words: [RecordingTranscriptWord]) -> Double {
        say.reduce(0) { sum, run in
            guard run.count == 2, run[0] < run[1], words.indices.contains(run[1]) else { return sum }
            return sum + (run[0]..<run[1]).reduce(0) { 
                let gap = words[$1 + 1].start - words[$1].end
                return gap > breath ? $0 + gap - 0.29 : $0  // Film.js keeps 0.29 around a join.
            }
        }
    }
    static func tight(_ say: [[Int]], _ words: [RecordingTranscriptWord]) -> [[Int]] {
        say.flatMap { run -> [[Int]] in
            guard run.count == 2, run[0] <= run[1], words.indices.contains(run[1]) else { return [run] }
            var out = [[run[0], run[0]]]
            for i in run[0]...run[1] where i > run[0] {
                if words[i].start - words[i - 1].end > breath { out.append([i, i]) } else { out[out.count - 1][1] = i }
            }
            return out
        }
    }

    /// The waiting changes, made. What comes back says what happened, in words for the person.
    func applied(to film: [String: Any], _ words: [RecordingTranscriptWord]) -> ([String: Any], [Change]) {
        var film = Self.named(film)
        var scenes = film["scenes"] as? [[String: Any]] ?? []
        var changes: [Change] = []
        func at(_ ref: String) -> Int? { scenes.firstIndex { $0["ref"] as? String == ref } }
        func say(_ i: Int) -> [[Int]] { Self.say(scenes[i]) }
        // Cuts go last, so nothing else loses its place.
        for move in moves {
            switch move {
            case .drop: break
            case .longer(let ref, let seconds):
                guard let i = at(ref) else { continue }
                scenes[i]["hold"] = ((scenes[i]["hold"] as? NSNumber)?.doubleValue ?? (say(i).isEmpty ? 1.8 : 0)) + seconds
                changes.append(Change(ref: ref, text: "Held \(Self.seconds(seconds)) longer"))
            case .tighter(let ref):
                guard let i = at(ref) else { continue }
                let was = Self.slack(say(i), words)
                guard was > 0 else { continue }
                scenes[i]["say"] = Self.tight(say(i), words)
                changes.append(Change(ref: ref, text: "Took out \(Self.seconds(max(0.1, was))) of breath"))
            case .back(let first, let last):
                guard first <= last, words.indices.contains(first), words.indices.contains(last), !scenes.isEmpty else { continue }
                // Next to the words it was said beside.
                if let i = scenes.indices.first(where: { say($0).contains { $0[1] == first - 1 } }), let run = say(i).firstIndex(where: { $0[1] == first - 1 }) {
                    var runs = say(i)
                    runs.insert([first, last], at: run + 1)
                    scenes[i]["say"] = runs
                    changes.append(Change(ref: scenes[i]["ref"] as? String, text: "Brought back \u{201C}\(Self.short(words, first, last))\u{201D}"))
                } else if let i = scenes.indices.first(where: { say($0).contains { $0[0] == last + 1 } }), let run = say(i).firstIndex(where: { $0[0] == last + 1 }) {
                    var runs = say(i)
                    runs.insert([first, last], at: run)
                    scenes[i]["say"] = runs
                    changes.append(Change(ref: scenes[i]["ref"] as? String, text: "Brought back \u{201C}\(Self.short(words, first, last))\u{201D}"))
                }
            case .pick(let id, let n):
                guard let question = questions.first(where: { $0.id == id }), question.options.indices.contains(n), let i = at(question.ref),
                    let set = (try? JSONSerialization.jsonObject(with: Data(question.options[n].set.utf8))) as? [String: Any]
                else { continue }
                scenes[i] = Self.merged(scenes[i], set)
                changes.append(Change(ref: question.ref, text: "Went with \(question.options[n].name)"))
            }
        }
        for case .drop(let ref) in moves {
            guard let i = at(ref), scenes.count > 1 else { continue }
            let text = Self.say(scenes[i]).first.flatMap { words.indices.contains($0[1]) ? Self.short(words, $0[0], $0[1]) : nil }
            scenes.remove(at: i)
            changes.append(Change(ref: scenes[min(i, scenes.count - 1)]["ref"] as? String, text: "Cut out " + (text.map { "\u{201C}\($0)\u{201D}" } ?? "a silent cut")))
        }
        if !scenes.isEmpty { scenes[0]["join"] = nil }
        film["scenes"] = scenes
        return (film, changes)
    }

    static func say(_ scene: [String: Any]) -> [[Int]] {
        (scene["say"] as? [[Any]] ?? []).compactMap { run in
            let two = run.compactMap { ($0 as? NSNumber)?.intValue }
            return two.count == 2 && two[0] <= two[1] ? two : nil
        }
    }
    /// What a model may change in a cut. Code, names and files are Gibbon's own.
    static func merged(_ scene: [String: Any], _ set: [String: Any]) -> [String: Any] {
        scene.merging(set.filter { !["ref", "code", "module"].contains($0.key) && !($0.value is NSNull) }) { $1 }
    }
    static func seconds(_ s: Double) -> String { s == 1 ? "1 second" : "\(s.formatted(.number.precision(.fractionLength(0...1)))) seconds" }
    private static func short(_ words: [RecordingTranscriptWord], _ first: Int, _ last: Int) -> String {
        let all = words[first...last].map(\.displayText)
        return all.prefix(6).joined(separator: " ").trimmingCharacters(in: CharacterSet(charactersIn: " ,.")) + (all.count > 6 ? "…" : "")
    }

    static func cuts(_ film: [String: Any], _ layout: FilmLayout, _ words: [RecordingTranscriptWord]) -> [Cut] {
        zip(film["scenes"] as? [[String: Any]] ?? [], layout.scenes).map { scene, laid in
            let say = say(scene)
            let text = say.filter { words.indices.contains($0[1]) }.map { words[$0[0]...$0[1]].map(\.displayText).joined(separator: " ") }.joined(separator: " ")
            return Cut(
                ref: scene["ref"] as? String ?? "", kind: laid.kind, at: laid.at, length: laid.length, say: say, heard: laid.heard.map { laid.at + $0.time },
                text: text.trimmingCharacters(in: .whitespaces))
        }
    }

    // MARK: On disk

    static func folder(of film: URL) -> URL {
        film.deletingLastPathComponent().appendingPathComponent("review-" + film.deletingPathExtension().lastPathComponent, isDirectory: true)
    }
    static func movie(_ n: Int, of film: URL) -> URL { folder(of: film).appendingPathComponent("v\(n).mp4") }
    static func plan(_ n: Int, of film: URL) -> [String: Any]? {
        (try? Data(contentsOf: folder(of: film).appendingPathComponent("v\(n).json"))).flatMap { try? JSONSerialization.jsonObject(with: $0) as? [String: Any] }
    }
    /// The words this version counts in. A take nobody talks in has made-up ones, so they are kept too.
    static func words(_ n: Int, of film: URL) -> [RecordingTranscriptWord] {
        (try? Data(contentsOf: folder(of: film).appendingPathComponent("v\(n)-words.json"))).flatMap { try? JSONDecoder().decode([RecordingTranscriptWord].self, from: $0) } ?? []
    }
    static func still(_ question: Question, _ n: Int, of film: URL) -> URL { folder(of: film).appendingPathComponent("ask-\(question.id.uuidString.prefix(8))-\(n).jpg") }
    static func fits(_ film: [String: Any], _ words: Int) -> Bool {
        (film["scenes"] as? [[String: Any]] ?? []).allSatisfy { say($0).allSatisfy { $0[0] >= 0 && $0[1] < words } }
    }
    static func load(_ film: URL) -> Review? {
        guard let data = try? Data(contentsOf: folder(of: film).appendingPathComponent("review.json")), let review = try? JSONDecoder().decode(Review.self, from: data),
            let last = review.latest, FileManager.default.fileExists(atPath: movie(last.n, of: film).path)
        else { return nil }
        return review
    }
    func save(_ film: URL) throws {
        let folder = Self.folder(of: film)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let writer = JSONEncoder()
        writer.outputFormatting = [.prettyPrinted, .sortedKeys]
        try writer.encode(self).write(to: folder.appendingPathComponent("review.json"), options: .atomic)
    }

    /// Adds the film that was just drawn as the next version. The older ones stay.
    @discardableResult
    static func keep(_ url: URL, _ film: [String: Any], _ layout: FilmLayout, _ words: [RecordingTranscriptWord], changes: [Change] = [], edit: (inout Review, Int) -> Void = { _, _ in })
        throws -> Review
    {
        var review = load(url) ?? Review()
        let n = (review.versions.map(\.n).max() ?? 0) + 1
        let files = FileManager.default
        try files.createDirectory(at: folder(of: url), withIntermediateDirectories: true)
        let movie = movie(n, of: url)
        try? files.removeItem(at: movie)
        try files.copyItem(at: url, to: movie)  // On the Mac's own disk format this is instant and takes no room.
        try JSONSerialization.data(withJSONObject: film, options: [.prettyPrinted, .sortedKeys]).write(to: folder(of: url).appendingPathComponent("v\(n).json"))
        try JSONEncoder().encode(words).write(to: folder(of: url).appendingPathComponent("v\(n)-words.json"))
        review.versions.append(Version(n: n, made: Date(), cuts: cuts(film, layout, words), length: layout.duration, changes: changes, from: review.latest?.n))
        edit(&review, n)
        try review.save(url)
        return review
    }

    /// A film made again from the start takes the old one's place. Its cuts get new names, and the old notes close.
    static func again(_ url: URL, _ film: [String: Any], _ layout: FilmLayout, _ words: [RecordingTranscriptWord]) throws {
        let old = load(url)
        try keep(url, film, layout, words, changes: old == nil ? [] : [Change(ref: nil, text: "Started over")]) { review, n in
            guard old != nil else { return }
            review.moves = []
            review.approved = nil
            for i in review.notes.indices where review.notes[i].answered == nil {
                review.notes[i].answered = n
                review.notes[i].replies.append(Reply(by: Brand.name, text: "You started over, so I left this one behind."))
            }
        }
    }
    /// Counts on from the last film's names, so cut 1 of a new film is never taken for cut 1 of the old one.
    static func fresh(_ film: [String: Any], at url: URL) -> [String: Any] {
        var film = film
        if let last = load(url)?.latest, let refs = plan(last.n, of: url)?["refs"] { film["refs"] = refs }
        film["scenes"] = (film["scenes"] as? [[String: Any]])?.map { scene in scene.filter { $0.key != "ref" } }
        return named(film)
    }

    // MARK: Files to hand out

    /// Captions with the times people heard the words in this version.
    static func captions(_ version: Version, _ words: [RecordingTranscriptWord]) -> String {
        func stamp(_ s: Double) -> String {
            let ms = Int((max(0, s) * 1000).rounded())
            return String(format: "%02d:%02d:%02d,%03d", ms / 3_600_000, ms / 60_000 % 60, ms / 1000 % 60, ms % 1000)
        }
        var lines: [(from: Double, to: Double, text: String)] = []
        for cut in version.cuts {
            let said = cut.say.flatMap { run in words.indices.contains(run[1]) ? Array(run[0]...run[1]) : [] }
            guard said.count == cut.heard.count else { continue }
            var row: [String] = []
            var from = 0.0
            for (i, word) in said.enumerated() {
                if row.isEmpty { from = cut.heard[i] }
                row.append(words[word].displayText)
                let over = cut.heard[i] + max(0.2, words[word].end - words[word].start)
                let stop = words[word].displayText.last.map { ".?!".contains($0) } ?? false
                if stop || row.joined(separator: " ").count > 38 || i == said.count - 1 {
                    lines.append((from, min(over, i + 1 < cut.heard.count ? cut.heard[i + 1] : cut.end), row.joined(separator: " ")))
                    row = []
                }
            }
        }
        return lines.filter { !$0.text.trimmingCharacters(in: .whitespaces).isEmpty }.enumerated().map { "\($0 + 1)\n\(stamp($1.from)) --> \(stamp($1.to))\n\($1.text)\n" }.joined(separator: "\n")
    }
    /// Three different moments, the longest cuts first, in the order they come.
    static func moments(_ version: Version) -> [Double] {
        version.cuts.sorted { $0.length > $1.length }.prefix(3).map { $0.at + $0.length * 0.6 }.sorted()
    }
}
