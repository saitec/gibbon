//  Schema.swift
//  The shape of every answer a model may give, and the one gate a plan passes through before Gibbon uses it.

import Foundation

/// Scenes Film/film.js can draw. `made` and `media` exist only when an agent draws or Sloosh makes something. test/sync.py keeps the two lists equal.
nonisolated enum SceneKind: String, CaseIterable, Sendable {
    case words, number, list, pile, compare, steps, screen, camera, ui, quote, end, made, media

    static func allowed(made: Bool, media: Bool) -> [SceneKind] { allCases.filter { ($0 != .made || made) && ($0 != .media || media) } }
}

/// JSON Schema, written as Swift. Order is kept, because models answer in the order they are asked.
nonisolated enum Schema {
    static let text = #"{"type":"string"}"#, number = #"{"type":"number"}"#, integer = #"{"type":"integer"}"#, flag = #"{"type":"boolean"}"#

    static func pick(_ choices: [String]) -> String { #"{"type":"string","enum":["# + choices.map { "\"\($0)\"" }.joined(separator: ",") + "]}" }
    static func list(_ item: String, _ size: ClosedRange<Int>? = nil) -> String {
        #"{"type":"array","items":"# + item + (size.map { ",\"minItems\":\($0.lowerBound),\"maxItems\":\($0.upperBound)" } ?? "") + "}"
    }
    static func object(_ fields: KeyValuePairs<String, String?>, required: [String] = []) -> String {
        let body = fields.compactMap { key, value in value.map { "\"\(key)\":\($0)" } }.joined(separator: ",")
        return #"{"type":"object""# + (required.isEmpty ? "" : #","required":["# + required.map { "\"\($0)\"" }.joined(separator: ",") + "]")
            + #","properties":{"# + body + "}}"
    }

    /// `whole` is false when only some fields of a scene are given.
    static func scene(made: Bool, media: Bool, whole: Bool = true) -> String {
        let side = object(["title": text, "items": list(text)])
        return object(
            [
                "kind": pick(SceneKind.allowed(made: made, media: media).map(\.rawValue)), "say": list(list(integer, 2...2)), "text": text,
                "items": list(text),
                "value": text, "from": number, "unit": text, "prefix": text, "left": side, "right": side,
                "screen": pick(["board", "chat", "dashboard", "store", "phone"]), "title": text, "action": text,
                "source": number, "crop": list(number, 4...4), "focus": list(number, 2...2), "zoom": number, "zoomOut": flag,
                "by": text, "line": text, "hold": number, "big": flag,
                "idea": made ? text : nil, "depth": made ? pick(["2d", "2.5d", "3d"]) : nil,
                "media": media ? text : nil, "front": media ? text : nil, "framed": media ? flag : nil,
                "move": media ? pick(["in", "out", "left", "right", "still"]) : nil,
            ], required: whole ? ["kind"] : [])
    }

    /// The next version of a film: every cut in order, an answer to each note, and at most two questions back.
    static func revision(made: Bool, media: Bool) -> String {
        let set = scene(made: made, media: media, whole: false)
        return object(
            [
                "cuts": list(object(["was": integer, "set": set, "redraw": made ? text : nil]), 1...40),
                "replies": list(object(["note": integer, "did": text, "cut": integer], required: ["note", "did"])),
                "questions": list(
                    object(
                        ["cut": integer, "ask": text, "lean": text, "used": integer, "options": list(object(["name": text, "set": set], required: ["name", "set"]), 2...3)],
                        required: ["cut", "ask", "lean", "used", "options"]), 0...2),
            ], required: ["cuts", "replies"])
    }

    static func film(made: Bool, media: Bool) -> String {
        let scene = scene(made: made, media: media)
        let shot = object(
            [
                "name": #"{"type":"string","pattern":"^[a-z0-9-]{1,24}$"}"#, "type": pick(["image", "video"]), "prompt": text, "cutout": flag,
                "from": text,
                "seconds": number, "shape": pick(["16:9", "9:16", "1:1", "3:4", "4:3"]),
            ], required: ["name", "type", "prompt"])
        return object(
            [
                "art": made ? text : nil, "pace": made ? pick(["fast", "medium", "slow"]) : nil, "shots": media ? list(shot, 0...10) : nil,
                "title": text, "template": pick(Look.all.map(\.id)), "scenes": list(scene, 3...22),
            ], required: ["title", "template", "scenes"] + (made ? ["art"] : []) + (media ? ["shots"] : []))
    }
}

nonisolated enum Plan {
    /// A plan is written by a model or read from a file, so nothing in it is taken on trust.
    /// Scene code is dropped unless Gibbon put it there itself.
    static func checked(_ film: [String: Any], keepingCode: Bool = false) -> [String: Any] {
        var film = film
        if !Look.all.contains(where: { $0.id == film["template"] as? String }) { film["template"] = Look.all[0].id }
        if Bed(rawValue: film["bed"] as? String ?? "") == nil { film["bed"] = nil }
        if Caption.named(film["say"] as? String) == nil { film["say"] = nil }
        if !keepingCode { film["media"] = nil }
        film["scenes"] = (film["scenes"] as? [Any] ?? []).compactMap { $0 as? [String: Any] }.prefix(40).map { scene in
            var scene = scene
            if SceneKind(rawValue: scene["kind"] as? String ?? "") == nil { scene["kind"] = SceneKind.words.rawValue }
            for (key, count) in [("crop", 4), ("focus", 2)] where (scene[key] as? [Any])?.compactMap({ $0 as? NSNumber }).count != count {
                scene[key] = nil
            }
            scene["module"] = nil
            if !keepingCode { scene["code"] = nil }
            return scene
        }
        return film
    }
}
