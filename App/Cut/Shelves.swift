//  Shelves.swift
//  Everything a person can choose from, on shelves, with a search across all of them.

import SwiftUI

/// A way to put your words on screen. Film/captions.js draws them and Draw/words.rs draws them again on the graphics chip.
nonisolated struct Caption: Identifiable, Sendable, Equatable {
    let id, name, line: String

    static let all: [Caption] = [
        .init(id: "plain", name: "Quiet pill", line: "Words light up as you say them"),
        .init(id: "skew", name: "Hot slant", line: "One big slanted word a line"),
        .init(id: "cobalt", name: "Big and small", line: "Tight stack, the key word tall"),
        .init(id: "bigword", name: "The one word", line: "Thin line, then one huge word"),
        .init(id: "boxed", name: "Word by word", line: "One word at a time, in a box"),
        .init(id: "two", name: "Two tones", line: "It starts pale and ends in colour"),
        .init(id: "marker", name: "Marker word", line: "A calm line, one word scribbled"),
        .init(id: "goldword", name: "Gold hero", line: "Small, big in gold, small"),
        .init(id: "mint", name: "Mint card", line: "Soft card, key words in black"),
        .init(id: "select", name: "Selected text", line: "The point, picked out in blue"),
        .init(id: "mixed", name: "Mixed type", line: "Poster caps and one glowing word"),
        .init(id: "script", name: "Gold script", line: "One word in proper handwriting"),
        .init(id: "strip", name: "Ink strip", line: "White on black, the point in red"),
        .init(id: "accent", name: "One in colour", line: "Bold white, one word glows"),
        .init(id: "inkstrip", name: "Comic strip", line: "Straight from a comic panel"),
        .init(id: "amberpill", name: "Amber pill", line: "The key word gets its own pill"),
        .init(id: "track", name: "Highlighter", line: "White card, amber over the point"),
        .init(id: "duo", name: "Two fonts", line: "Quiet words lean, loud ones stand"),
        .init(id: "comic", name: "Marker shout", line: "All in felt tip"),
        .init(id: "label", name: "Paper label", line: "A strip of paper with your words"),
        .init(id: "pen", name: "Yellow pen", line: "Notebook words, one highlighted"),
        .init(id: "book", name: "Bedtime book", line: "Old serif, soft light"),
    ]
    static func named(_ id: String?) -> Caption? { all.first { $0.id == id } }
}

/// What plays underneath. Sound/bed-<id>.m4a, each a clean loop at the same loudness.
nonisolated enum Bed: String, CaseIterable, Identifiable, Sendable {
    case calm, focus, warm, guitar, groove, kitchen, bright, disco, drive, machine, heist, noir, none
    var id: String { rawValue }
    var name: String {
        switch self {
        case .calm: "Calm and airy"
        case .focus: "Soft pulse"
        case .warm: "Warm keys"
        case .guitar: "Muted guitar"
        case .groove: "Easy groove"
        case .kitchen: "Pots and pans funk"
        case .bright: "Bright and quick"
        case .disco: "Disco house"
        case .drive: "Driving beat"
        case .machine: "Dark machine"
        case .heist: "Heist bass"
        case .noir: "Detective noir"
        case .none: "No music"
        }
    }
}

enum Shelf: String, CaseIterable, Identifiable {
    case starters = "Start here"
    case looks = "Looks"
    case worlds = "Worlds"
    case stories = "Stories"
    case films = "Ads and launches"
    case talking = "You talking"
    case channels = "Channels"
    case captions = "Captions"
    var id: String { rawValue }

    static func of(_ kind: EditKind) -> [Shelf] {
        switch kind {
        case .quick: [.looks, .captions]
        case .agentic: [.starters, .stories, .films, .talking, .channels, .looks, .captions]
        case .immersive: [.worlds, .stories, .films, .talking, .channels, .looks, .captions]
        }
    }
    private var group: EditStyle.Group? {
        switch self {
        case .stories: .stories
        case .films: .films
        case .talking: .talking
        case .channels: .channels
        default: nil
        }
    }

    /// One card on a shelf, and what pressing it does.
    struct Card: Identifiable {
        let id, name, line: String, source: Thumb.Source, chosen: Bool
        var more = "", shot: Double?
        let pick: () -> Void
        func fits(_ words: [String]) -> Bool {
            let all = "\(name) \(line) \(more)"
            return words.allSatisfy { all.localizedStandardContains($0) }
        }
    }

    func cards(_ cutter: Cutter) -> [Card] {
        func template(_ one: Template) -> Card {
            let style = EditStyle.named(one.style)
            return Card(
                id: "\(rawValue) \(one.id)", name: one.name, line: one.line, source: Thumb.shipped(one.card.group, one.card.id), chosen: cutter.template == one,
                more: style?.best ?? "", shot: style?.shot
            ) { cutter.template = cutter.template == one ? nil : one }
        }
        switch self {
        case .starters: return Template.starters.map(template)
        case .worlds: return Template.of(.immersive).map(template)
        case .looks where cutter.kind == .quick: return Template.of(.quick).map(template)
        case .looks:
            return [
                Card(id: "look", name: "Pick for me", line: "Gibbon has good taste", source: Thumb.shipped("looks", "pick"), chosen: cutter.look == nil) { cutter.look = nil }
            ] + Look.all.map { look in
                Card(id: "look \(look.id)", name: look.name, line: look.use, source: Thumb.shipped("looks", look.id), chosen: cutter.look == look.id) { cutter.look = look.id }
            }
        case .captions:
            return [
                Card(id: "say", name: "Match the look", line: "Every look has one that suits it", source: Thumb.shipped("captions", "pick"), chosen: cutter.caption == nil) { cutter.caption = nil }
            ] + Caption.all.map { one in
                Card(id: "say \(one.id)", name: one.name, line: one.line, source: Thumb.shipped("captions", one.id), chosen: cutter.caption == one.id) { cutter.caption = one.id }
            }
        case .stories, .films, .talking, .channels:
            let styles = EditStyle.all.filter { $0.group == group }
            if cutter.kind == .agentic { return styles.compactMap { Template.named("motion-" + $0.id) }.map(template) }
            return styles.map { style in
                Card(
                    id: style.id, name: style.name, line: style.line, source: Thumb.shipped(style.group.rawValue, style.id), chosen: cutter.style == style, more: style.best ?? "",
                    shot: style.shot
                ) { cutter.style = cutter.style == style ? nil : style }
            }
        }
    }
    /// What is lying on this shelf that the film will use.
    func holds(_ cutter: Cutter) -> Bool {
        switch self {
        case .starters, .worlds: cutter.template != nil && (self == .worlds || Template.starters.contains { $0 == cutter.template })
        case .looks: cutter.look != nil
        case .captions: cutter.caption != nil
        default: cutter.style?.group == group
        }
    }
}

/// The shelves by name, one row, and it scrolls sideways when the window is small.
struct ShelfRow: View {
    let cutter: Cutter
    @Binding var open: Shelf
    var body: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 6) {
                ForEach(Shelf.of(cutter.kind)) { one in
                    Button { open = one } label: {
                        HStack(spacing: 6) {
                            Text(one.rawValue)
                            if one.holds(cutter) { Circle().fill(Color.accentColor).frame(width: 6, height: 6).accessibilityLabel("Something chosen") }
                        }
                        .font(.system(size: 14, weight: open == one ? .bold : .medium)).foregroundStyle(open == one ? Sloosh.words : Sloosh.soft)
                        .padding(.horizontal, 14).frame(height: 34).background(open == one ? Sloosh.card : .clear, in: .capsule).contentShape(.capsule)
                    }
                    .buttonStyle(.plain).accessibilityAddTraits(open == one ? .isSelected : [])
                }
            }
        }
        .scrollIndicators(.never)
    }
}
