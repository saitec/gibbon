//  NotchGibbon.swift
//  He lives in the notch. He climbs down to count you in, climbs away when you start, dances to your voice, naps while you pause, and cheers when the take is safe.
//  Four small films, cut out by tools/moves.py and kept as sheets of pictures. No video player: a Mac has only a few of those, and the recording needs them.

import AppKit
import SwiftUI

enum GibbonMove: String, CaseIterable {
    case play, climb, cheer, doze
    static let rate = 24.0, side = 288, across = 10
}

/// The pictures, read once off the main thread and let go when the notch is empty again.
@MainActor @Observable
final class GibbonMoves {
    static let shared = GibbonMoves()
    private(set) var frames: [GibbonMove: [CGImage]] = [:]
    @ObservationIgnored private var loading: Task<Void, Never>?

    func load() {
        guard loading == nil, frames.isEmpty else { return }
        loading = Task {
            await withTaskGroup(of: (GibbonMove, [CGImage]).self) { group in
                for move in GibbonMove.allCases { group.addTask { (move, Self.read(move)) } }
                for await (move, pictures) in group where !Task.isCancelled { frames[move] = pictures }
            }
        }
    }
    func ready() async { load(); await loading?.value }
    func drop() { loading?.cancel(); loading = nil; frames = [:] }

    nonisolated static func read(_ move: GibbonMove) -> [CGImage] {
        let urls = Bundle.main.urls(forResourcesWithExtension: "webp", subdirectory: "Mascot") ?? [], start = "move-\(move.rawValue)-", side = GibbonMove.side
        guard let url = urls.first(where: { $0.lastPathComponent.hasPrefix(start) }), let count = Int(url.deletingPathExtension().lastPathComponent.dropFirst(start.count)),
            let source = CGImageSourceCreateWithURL(url as CFURL, nil), let packed = CGImageSourceCreateImageAtIndex(source, 0, nil),
            let page = CGContext(data: nil, width: packed.width, height: packed.height, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue)
        else { return [] }
        // Unpacked here, or the first showing of every picture would unpack the whole sheet again.
        page.draw(packed, in: CGRect(x: 0, y: 0, width: packed.width, height: packed.height))
        guard let open = page.makeImage() else { return [] }
        return (0..<count).compactMap { open.cropping(to: CGRect(x: $0 % GibbonMove.across * side, y: $0 / GibbonMove.across * side, width: side, height: side)) }
    }
}

/// What he's up to. The same second always gives the same picture, so it can be tested.
enum GibbonAct: Equatable {
    /// Down from the notch, then he plays until something happens.
    case arrive
    /// Back up, and gone.
    case leave
    /// Down, a wave, and up again.
    case peek
    case doze, cheer, listen

    static let climbs = 1.0
    static let visit = 3.6

    /// Which picture to show, or nil when he isn't there.
    func picture(at t: Double, counts: [GibbonMove: Int]) -> (move: GibbonMove, index: Int)? {
        func up(_ part: Double) -> (GibbonMove, Int)? {
            guard let n = counts[.climb], n > 0, part < 1 else { return nil }
            return (.climb, min(n - 1, max(0, Int(part * Double(n)))))
        }
        func loop(_ move: GibbonMove, _ t: Double) -> (GibbonMove, Int)? {
            guard let n = counts[move], n > 1 else { return nil }
            // There and back, so no loop ever jumps.
            let step = Int(max(0, t) * GibbonMove.rate) % (2 * n - 2)
            return (move, step < n ? step : 2 * n - 2 - step)
        }
        /// Only some of a move, there and back.
        func part(_ move: GibbonMove, _ range: ClosedRange<Double>, _ t: Double) -> (GibbonMove, Int)? {
            guard let n = counts[move], n > 1 else { return nil }
            let first = Int(range.lowerBound * Double(n - 1)), long = max(1, Int(range.upperBound * Double(n - 1)) - first), step = Int(max(0, t) * GibbonMove.rate) % (2 * long)
            return (move, first + (step < long ? step : 2 * long - step))
        }
        func once(_ move: GibbonMove, _ t: Double) -> (GibbonMove, Int)? { counts[move].flatMap { $0 > 0 ? (move, min($0 - 1, Int(max(0, t) * GibbonMove.rate))) : nil } }
        let down = Self.climbs
        switch self {
        case .arrive: return t < down ? up(1 - max(0.001, t) / down) : loop(.play, t - down)
        case .leave: return up(t / down)
        case .peek:
            if t < down { return up(1 - max(0.001, t) / down) }
            return t < Self.visit - down ? part(.play, 0.7...1, t - down) : up((t - Self.visit + down) / down)
        case .doze: return t < down ? up(1 - max(0.001, t) / down) : loop(.doze, (t - down) * 0.5)
        case .cheer: return once(.cheer, t * 1.25)
        case .listen:
            // Mostly he hangs there and hears you out. Then his fist goes along with it.
            let beat = t.truncatingRemainder(dividingBy: 7)
            return beat < 4 ? part(.play, 0...0.06, beat * 0.25) : part(.cheer, 0.14...0.36, beat - 4)
        }
    }
}

struct NotchGibbon: View {
    let act: GibbonAct, height: CGFloat
    /// For a picture of one moment.
    var at: Double?
    @State private var moves = GibbonMoves.shared
    @State private var ear = Ear.shared
    @State private var since = Date.now
    @Environment(\.accessibilityReduceMotion) private var still

    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / 30, paused: still || at != nil)) { now in
            let t = at ?? now.date.timeIntervalSince(since)
            if still || moves.frames.isEmpty {
                // Not unpacked yet, or no moving pictures please: he just hangs there.
                if act != .leave, act != .peek { GibbonPicture(pose: act == .doze ? "hang-blink" : "hang").frame(width: height, height: height) }
            } else if let (move, index) = act.picture(at: t, counts: moves.frames.mapValues(\.count)), let pictures = moves.frames[move], pictures.indices.contains(index) {
                Image(decorative: pictures[index], scale: 1).resizable().interpolation(.high).frame(width: height, height: height)
                    .rotationEffect(.degrees(sway(t)), anchor: UnitPoint(x: 0.36, y: 0))
            }
        }
        .frame(width: height, height: height).accessibilityHidden(true)
        .onChange(of: act) { since = .now }.task { moves.load() }
    }
    /// The louder you are, the more he swings.
    private func sway(_ t: Double) -> Double {
        switch act {
        case .listen: sin(t * 3.4) * (2 + 12 * min(1, ear.level))
        case .doze where t > GibbonAct.climbs: sin(t * 1.1) * 4
        default: 0
        }
    }
}

/// While the notch is folded he dangles under it now and then: he waves you off, looks in every minute, and naps while you're paused.
struct NotchVisitor: View {
    let paused: Bool, time: () -> TimeInterval
    @State private var act: GibbonAct?
    @State private var visits = 0
    static func act(paused: Bool, minute: Int, last: Int) -> GibbonAct? { paused ? .doze : minute > last && minute > 0 ? .peek : nil }
    var body: some View {
        ZStack { if let act { NotchGibbon(act: act, height: 104).id(visits) } }
            .frame(width: 104, height: 104).allowsHitTesting(false)
            .task(id: paused) {
                if paused { return send(.doze) }
                if act == .doze || time() < 3 { send(.leave) }
                var last = Int(time() / 60)
                while !Task.isCancelled {
                    try? await Task.sleep(for: .seconds(1))
                    let minute = Int(time() / 60)
                    if Self.act(paused: false, minute: minute, last: last) == .peek { send(.peek) }
                    last = minute
                }
            }
    }
    private func send(_ next: GibbonAct) { act = next; visits += 1 }
}
