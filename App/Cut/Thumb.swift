//  Thumb.swift
//  Every choice has a picture, and the picture plays when the pointer is on it.

import AppKit
import ImageIO
import SwiftUI

struct Thumb: View {
    /// A clip that ships with Gibbon, or stills that came with someone's skill.
    enum Source: Equatable {
        case clip(URL?)
        case stills([URL])
    }
    let source: Source, playing: Bool
    /// Stands in when a skill has no picture yet: its own first words.
    var words = ""
    @Environment(\.accessibilityReduceMotion) private var still

    static func shipped(_ group: String, _ id: String) -> Source {
        .clip(Bundle.main.url(forResource: id, withExtension: "webp", subdirectory: "Previews/\(group)"))
    }

    var body: some View {
        switch source {
        case .clip(let url?): Player(url: url, playing: playing && !still)
        case .stills(let files) where !files.isEmpty: Flip(files: files, playing: playing && !still)
        default:
            Text(words).font(.system(size: 10)).foregroundStyle(Sloosh.soft).padding(10).frame(
                maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading
            ).background(Sloosh.quiet).clipped()
        }
    }

    private struct Flip: View {
        let files: [URL], playing: Bool
        @State private var pictures: [NSImage] = []
        var body: some View {
            TimelineView(.periodic(from: .now, by: playing ? 0.4 : 3600)) { now in
                let at = playing && !pictures.isEmpty ? Int(now.date.timeIntervalSinceReferenceDate / 0.4) % pictures.count : 0
                if pictures.indices.contains(at) {
                    Color.clear.overlay { Image(nsImage: pictures[at]).resizable().scaledToFill() }.clipped()
                } else {
                    Sloosh.quiet
                }
            }
            .task(id: files) { pictures = files.prefix(12).compactMap(NSImage.init(contentsOf:)) }
        }
    }

    private struct Player: NSViewRepresentable {
        let url: URL, playing: Bool
        func makeNSView(context: Context) -> Screen {
            let view = Screen()
            view.open(url)
            return view
        }
        func updateNSView(_ view: Screen, context: Context) {
            if view.url != url { view.open(url) }
            view.play(playing)
        }
        static func dismantleNSView(_ view: Screen, coordinator: ()) { view.play(false) }
    }

    /// The first frame of every clip is its best moment, so it doubles as the still.
    final class Screen: NSView {
        private static var posters: [URL: CGImage] = [:]
        private(set) var url: URL?
        private var run = 0, going = false

        override init(frame: NSRect) {
            super.init(frame: frame)
            wantsLayer = true
            layer?.contentsGravity = .resizeAspectFill
            layer?.masksToBounds = true
        }
        required init?(coder: NSCoder) { nil }

        func open(_ url: URL) {
            run += 1
            going = false
            self.url = url
            if Self.posters[url] == nil, let source = CGImageSourceCreateWithURL(url as CFURL, nil) {
                Self.posters[url] = CGImageSourceCreateImageAtIndex(source, 0, nil)?.small(400)
            }  // Redrawn, because some of the system reads WebP's blue as red.
            show(Self.posters[url])
        }
        func play(_ on: Bool) {
            guard on != going, let url else { return }
            going = on
            run += 1
            let mine = run
            guard on else { return show(Self.posters[url]) }
            CGAnimateImageAtURLWithBlock(url as CFURL, nil) { [weak self] _, image, stop in
                MainActor.assumeIsolated {
                    guard let self, self.run == mine else {
                        stop.pointee = true
                        return
                    }
                    self.show(image)
                }
            }
        }
        private func show(_ image: CGImage?) {
            CATransaction.begin()
            CATransaction.setDisableActions(true)
            layer?.contents = image
            CATransaction.commit()
        }
    }
}

/// A picture, a name, and a line saying what you get.
struct StyleCard: View {
    let name: String, line: String, source: Thumb.Source, chosen: Bool
    var words = "", shot: Double?
    let pick: () -> Void
    @State private var over = false

    var body: some View {
        Button(action: pick) {
            VStack(alignment: .leading, spacing: 0) {
                Thumb(source: source, playing: over, words: words).aspectRatio(16 / 9, contentMode: .fit).frame(maxWidth: .infinity)
                VStack(alignment: .leading, spacing: 1) {
                    HStack(spacing: 5) {
                        Text(name).font(.system(size: 13, weight: .semibold)).foregroundStyle(Sloosh.words)
                        if chosen { Image(systemName: "checkmark").font(.system(size: 10, weight: .bold)).foregroundStyle(Sloosh.ring) }
                    }.lineLimit(1)
                    Text(line).font(.system(size: 11.5)).foregroundStyle(Sloosh.soft).lineLimit(1)
                    if let shot { Rhythm(shot: shot).frame(height: 5).padding(.top, 5) }
                }
                .padding(.horizontal, 9).padding(.top, 6).padding(.bottom, 8)
            }
            .background(Sloosh.card).clipShape(.rect(cornerRadius: 12))
            .overlay { RoundedRectangle(cornerRadius: 12).strokeBorder(chosen ? Sloosh.ring : Sloosh.line, lineWidth: chosen ? 2.5 : 1) }
            .contentShape(.rect)
        }
        .buttonStyle(.plain).onHover { over = $0 }.accessibilityLabel("\(name). \(line)").accessibilityAddTraits(chosen ? .isSelected : [])
    }
}

/// Twenty-four seconds of cuts at the measured pace.
struct Rhythm: View {
    let shot: Double
    var body: some View {
        Canvas { context, size in
            var at = 0.0
            var n = 0
            while at < 24 {
                let next = min(24, at + shot)
                let x = at / 24 * size.width
                context.fill(
                    Path(roundedRect: CGRect(x: x, y: 0, width: max(1, (next - at) / 24 * size.width - 2), height: size.height), cornerRadius: 2),
                    with: .color(Sloosh.words.opacity(n % 2 == 0 ? 0.45 : 0.2)))
                at = next
                n += 1
            }
        }
        .accessibilityHidden(true)
    }
}
