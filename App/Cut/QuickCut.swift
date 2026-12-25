//  QuickCut.swift
//  The edit that needs nobody: no account, no internet. Rules on this Mac read the transcript and the clicks,
//  take out the ums, the restarts and the dead air, zoom where you clicked, and hand Film/film.js an ordinary film.

import Foundation

nonisolated enum QuickCut {
    struct Press: Sendable { let time, x, y: Double }
    /// A run of words that belongs together, both ends included.
    struct Phrase: Equatable, Sendable { var first, last: Int }

    private static let fillers: Set<String> = ["um", "umm", "uh", "uhh", "uhm", "er", "erm", "hmm", "mm", "mhm", "ah"]
    private static let throwaways: Set<String> = [
        "okay", "ok", "so", "right", "yeah", "alright", "well", "like", "anyway", "and", "but", "cool", "sorry",
    ]
    private static let common: Set<String> = [
        "this", "that", "with", "have", "from", "they", "your", "what", "when", "then", "there", "here", "just", "like", "will", "would", "could",
        "because", "about", "which", "going", "really", "very", "into", "them", "these", "those", "been", "were", "also", "some", "want", "know",
        "thing", "things",
    ]

    static func plain(_ text: String) -> String { String(text.lowercased().unicodeScalars.filter { CharacterSet.alphanumerics.contains($0) }) }

    /// Words worth hearing, as short runs. A run breaks at a pause, at a full stop, and wherever something was taken out.
    static func phrases(_ words: [RecordingTranscriptWord]) -> [Phrase] {
        let said = words.map { plain($0.displayText) }
        var drop = Set(said.indices.filter { fillers.contains(said[$0]) })
        // "we can we can ship": keep the last try, up to four words back.
        for size in stride(from: 4, through: 1, by: -1) {
            for i in said.indices where i + size * 2 <= said.count {
                let a = said[i..<i + size]
                let b = said[(i + size)..<(i + size * 2)]
                guard a.elementsEqual(b), size > 1 || said[i].count > 1, size > 1 || !["very", "really", "no", "yes", "bye"].contains(said[i]) else {
                    continue
                }
                drop.formUnion(i..<i + size)
            }
        }
        var out: [Phrase] = []
        var open: Phrase?
        func close() {
            if let open { out.append(open) }
            open = nil
        }
        for i in words.indices {
            if drop.contains(i) {
                close()
                continue
            }
            // Apple's transcriber often leaves "um" out altogether. What stays behind is a hole in the timing.
            if open != nil, words[i].start - words[i - 1].end > 0.5 { close() }
            if open == nil { open = Phrase(first: i, last: i) } else { open?.last = i }
            if let end = words[i].displayText.last, ".?!".contains(end) { close() }
        }
        close()
        // A run that is only "okay so" says nothing. One that stops after two words with no full stop was a false start.
        return out.enumerated().filter { index, phrase in
            let run = phrase.first...phrase.last
            if run.allSatisfy({ throwaways.contains(said[$0]) }) { return false }
            let finished = words[phrase.last].displayText.last.map { ".?!,".contains($0) } ?? false
            let gap = phrase.last + 1 < words.count ? words[phrase.last + 1].start - words[phrase.last].end : 0
            return run.count > 2 || finished || gap < 0.5 || index == out.count - 1
        }.map(\.element)
    }

    /// Empty words that cover a take nobody talks in. There is a new one at every click, so each click can get its close-up.
    static func silence(_ duration: Double, _ presses: [Press]) -> [RecordingTranscriptWord] {
        let end = max(0.3, duration - 0.2)
        var starts = [0.0]
        for press in presses.sorted(by: { $0.time < $1.time }) where press.time - 1.2 - starts.last! > 5 && end - press.time > 3 {
            starts.append(press.time - 1.2)
        }
        return starts.indices.compactMap { i in
            let part: [String: Any] = ["text": "", "start": starts[i], "end": i + 1 < starts.count ? starts[i + 1] : end]
            return (try? JSONSerialization.data(withJSONObject: part)).flatMap { try? JSONDecoder().decode(RecordingTranscriptWord.self, from: $0) }
        }
    }

    static func length(_ phrase: Phrase, _ words: [RecordingTranscriptWord]) -> Double { words[phrase.last].end - words[phrase.first].start + 0.3 }

    /// Keeps the sentences that carry the most, in the order they were said. The first and last always stay.
    static func shorten(_ phrases: [Phrase], _ words: [RecordingTranscriptWord], to seconds: Double) -> [Phrase] {
        guard phrases.reduce(0, { $0 + length($1, words) }) > seconds, phrases.count > 2 else { return phrases }
        var counts: [String: Int] = [:]
        for word in words {
            let w = plain(word.displayText)
            if w.count > 3, !common.contains(w) { counts[w, default: 0] += 1 }
        }
        func worth(_ phrase: Phrase) -> Double {
            let run = (phrase.first...phrase.last).map { words[$0].displayText }
            let text = run.joined(separator: " ").lowercased()
            var score = run.reduce(0.0) { $0 + log(1 + Double(counts[plain($1)] ?? 0)) } / Double(max(4, run.count))
            if text.contains(where: \.isNumber) { score += 0.5 }
            if ["because", "that's why", "the point", "means", "imagine", "instead", "the problem", "important", "so that"].contains(
                where: text.contains)
            {
                score += 0.35
            }
            return run.count < 4 ? score * 0.5 : score
        }
        var kept: Set<Int> = [0, phrases.count - 1]
        var used = length(phrases[0], words) + length(phrases[phrases.count - 1], words)
        for (index, phrase) in phrases.enumerated().sorted(by: { (worth($0.element), -$0.offset) > (worth($1.element), -$1.offset) })
        where !kept.contains(index) && used + length(phrase, words) <= seconds {
            kept.insert(index)
            used += length(phrase, words)
        }
        return phrases.enumerated().filter { kept.contains($0.offset) }.map(\.element)
    }

    /// `seconds` 0 keeps everything worth hearing.
    static func film(words: [RecordingTranscriptWord], presses: [Press], camera: Bool, face: Bool, look: String?, shape: String, seconds: Double,
        talking: Bool = true)
        -> [String: Any]
    {
        var chosen = talking ? phrases(words) : words.indices.map { Phrase(first: $0, last: $0) }
        if chosen.isEmpty { chosen = [Phrase(first: 0, last: words.count - 1)] }
        if seconds > 0 { chosen = shorten(chosen, words, to: seconds) }
        // Runs share a scene until it is long enough to change the picture.
        var groups: [[Phrase]] = []
        var length = 0.0
        for phrase in chosen {
            if groups.isEmpty || length > 4.5 {
                groups.append([])
                length = 0
            }
            groups[groups.count - 1].append(phrase)
            length += Self.length(phrase, words)
        }
        var scenes: [[String: Any]] = []
        var near = false
        for (index, group) in groups.enumerated() {
            var scene: [String: Any] = ["say": group.map { [$0.first, $0.last] }]
            if index > 0 { scene["join"] = true }
            if camera {
                scene["kind"] = "camera"
                near.toggle()
                if !near { scene["crop"] = [0.09, 0.03, 0.82, 0.82] }
            } else {
                scene["kind"] = "screen"
                if face { scene["face"] = true }
                // The first click in a scene is what it is about. Give its second on the film's own clock.
                var at = 0.03
                find: for phrase in group {
                    let from = words[phrase.first].start
                    let to = words[phrase.last].end
                    if let press = presses.first(where: { $0.time >= from && $0.time <= to }) {
                        scene["focus"] = [press.x, press.y]
                        scene["zoom"] = 1.55
                        scene["zoomAt"] = max(0, at + press.time - from - 0.7)
                        scene["zoomOut"] = true
                        break find
                    }
                    at += to - from + 0.2
                }
            }
            scenes.append(scene)
        }
        return ["title": "Quick edit", "template": look ?? (camera ? "daylight" : "lab"), "aspect": shape, "captions": talking, "scenes": scenes]
    }
}
