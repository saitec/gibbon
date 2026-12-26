//  Template.swift
//  Ready-made starting points for each edit. A template is a look, a way of cutting, and a few words for the director.

import Foundation

nonisolated struct Template: Identifiable, Sendable, Equatable {
    let id: String, kind: EditKind, name, line: String
    /// Where its moving card lies in Previews/.
    let card: (group: String, id: String)
    var look: String?, style: String?, depth: Depth?
    /// What the director is told, on top of the person's own note.
    var brief = ""

    static func == (a: Template, b: Template) -> Bool { a.id == b.id }

    private static func quick(_ look: String, _ name: String, _ line: String) -> Template {
        .init(id: "quick-" + look, kind: .quick, name: name, line: line, card: ("looks", look), look: look)
    }
    private static func motion(_ style: String, _ look: String?, _ depth: Depth) -> Template? {
        EditStyle.named(style).map {
            .init(
                id: "motion-" + style, kind: .agentic, name: $0.name, line: $0.line, card: ($0.group.rawValue, style), look: look, style: style, depth: depth)
        }
    }
    private static func world(_ id: String, _ name: String, _ line: String, _ brief: String) -> Template {
        .init(id: "world-" + id, kind: .immersive, name: name, line: line, card: ("worlds", id), depth: .solid, brief: brief + " " + rules)
    }
    private static let rules =
        "Build the world once in \"art\", with the exact size, place and colour of its landmarks, and keep every made scene inside it, so the film feels like one trip through one place. Move between ideas by moving the camera. Make at most two video shots and use them for moments a camera could not reach. Leave the speaker exactly as recorded: never redraw them, change what they do, or put them somewhere they were not. No generated people."

    /// Six with a name of their own come first. After that, every other look.
    private static let quicks: [Template] = {
        let first = [
            quick("daylight", "Clean", "Bright, friendly, out of the way"),
            quick("fireside", "Just you", "Warm and close, big on your face"),
            quick("stage", "Keynote", "Black stage, big words"),
            quick("pop", "Loud", "Halftone dots and fat type"),
            quick("press", "Front page", "Your news, set like news"),
            quick("scrap", "Scrapbook", "Paper, tape, a bit wonky"),
        ]
        return first + Look.all.filter { look in !first.contains { $0.look == look.id } }.map { quick($0.id, $0.name, $0.use) }
    }()
    /// Every way of cutting there is. Newer styles say themselves which look and how much depth suits them.
    private static let motions: [Template] = {
        let first = [
            motion("object-lab", "stage", .solid), motion("giant-words", "pop", .layered), motion("cutout-proof", nil, .layered),
            motion("torn-paper", "scrap", .layered), motion("growing-diagram", "blueprint", .flat), motion("kurzgesagt", "blocks", .flat),
            motion("vox", "press", .mix), motion("johnny-harris", "field", .layered), motion("fireship", "terminal", .mix),
            motion("calm-chapters", "fireside", .layered), motion("demo-tour", "midnight", .layered), motion("grid-card", "grid", .flat),
            motion("marked-page", "press", .layered), motion("step-cards", "daylight", .flat), motion("3blue1brown", "chalk", .flat),
            motion("bill-wurtz", "blocks", .flat), motion("oversimplified", "toon", .flat), motion("reallifelore", "atlas", .layered),
        ].compactMap(\.self)
        return first + EditStyle.all.filter { style in !first.contains { $0.style == style.id } }.compactMap { motion($0.id, $0.look, $0.depth.flatMap(Depth.init(style:)) ?? .mix) }
    }()
    /// What a new person sees first: one good one of every sort.
    static let starters: [Template] = [
        "weak-link", "one-long-zoom", "giant-words", "one-big-place", "cutout-proof", "this-or-that", "object-lab", "side-slice", "torn-paper", "storybook-stage", "one-lamp", "countdown-map", "growing-diagram",
        "cracked-clay", "opening-credits", "live-race",
    ].compactMap { named("motion-" + $0) }

    static let all: [Template] =
        quicks + motions
        + [
            world(
                "place", "3D world", "One big place, built from your words",
                "Turn the talk into one large 3D place that the camera travels through from the first second to the last. Give each main idea a landmark the size of a building, standing where the last one can still be seen behind it. The real recording plays on a screen that belongs to the place."
            ),
            world(
                "planet", "Tiny planet", "Your story on a very small globe",
                "The whole film happens on one tiny round planet, seen from outside. Each idea is something that stands on it: a house, a tree, a machine. The planet turns to bring the next one up. End with the whole planet in the frame."
            ),
            world(
                "theatre", "Paper theatre", "Pop-up pages with real depth",
                "The film is a pop-up book in a dark room. Each idea is a spread whose paper layers stand up on fold lines when they are named, lit from one side so they throw real shadows. Thick paper, cut edges, no outlines."
            ),
            world(
                "night", "Night city", "Lit windows, wet streets",
                "The film is a city at night seen from above and from the street. Each idea lights up a building, and what matters is shown behind its windows. Warm window light on dark blue, wet ground that reflects it. No neon signs and no purple."
            ),
            world(
                "islands", "Floating islands", "One idea, one island",
                "Each idea has its own island floating in soft daylight above clouds. The camera glides from one to the next, and a bridge drops in place when two ideas belong together. Grass, stone and wood, with a few very large objects."
            ),
            world(
                "onward", "Carry it on", "Starts on your screen, then goes further",
                "Open on the real recording filling the frame. Then pull back: the screen turns out to be standing in a place that belongs to its subject, and the film carries on from there. Return to the real screen each time the speaker shows something, and end where it began."
            ),
        ]
    static func of(_ kind: EditKind) -> [Template] { all.filter { $0.kind == kind } }
    static func named(_ id: String?) -> Template? { all.first { $0.id == id } }
}
