//  Notch.swift
//  While you record, the top of the screen is the recorder. It grows out of the notch, wraps the island, or hangs a small one of its own.
//  Written from scratch. The idea of living in the notch is an old one; the drawing and the code are ours.

import AppKit
import SwiftUI

/// What sits at the top of a screen, in points. `drop` is how far below the edge it starts.
struct Crown: Equatable {
    enum Kind: String { case notch, island, none }
    var kind: Kind, size: CGSize, drop: CGFloat, middle: CGFloat

    /// The MacBook Pros Apple lists with PROLED and the Dynamic Island. macOS has no call that says "island", so it goes by name.
    static let islands: Set<String> = ["Mac17,10", "Mac17,11", "Mac17,12", "Mac17,13"]

    /// Only numbers in, so every Mac can be tried on any Mac.
    static func of(model: String, builtIn: Bool, frame: CGRect, safeTop: CGFloat, left: CGRect?, right: CGRect?, bar: CGFloat) -> Crown {
        // The hole is whatever macOS leaves between the two free areas beside it.
        let gap = left.flatMap { l in right.map { r in CGRect(x: l.maxX, y: 0, width: r.minX - l.maxX, height: max(l.height, r.height)) } }
        let hole = gap.flatMap { $0.width > 20 && $0.width < frame.width / 2 ? $0 : nil }
        if builtIn, islands.contains(model) {
            // Apple doesn't publish its size. Without the free areas, cover a little more than the camera could need.
            let high = max(safeTop, bar, 30)
            return Crown(kind: .island, size: CGSize(width: hole?.width ?? 150, height: high - 6), drop: 3, middle: hole?.midX ?? frame.midX)
        }
        if safeTop > 0, let hole { return Crown(kind: .notch, size: CGSize(width: hole.width, height: safeTop), drop: 0, middle: hole.midX) }
        return Crown(kind: .none, size: CGSize(width: 0, height: 30), drop: bar > 30 ? (bar - 30) / 2 : 4, middle: frame.midX)
    }
    static func on(_ screen: NSScreen) -> Crown {
        let id = ActiveDisplayResolver.displayID(for: screen) ?? 0
        return of(model: model, builtIn: CGDisplayIsBuiltin(id) != 0, frame: screen.frame, safeTop: screen.safeAreaInsets.top, left: screen.auxiliaryTopLeftArea, right: screen.auxiliaryTopRightArea, bar: screen.frame.maxY - screen.visibleFrame.maxY)
    }
    static let model: String = {
        var size = 0
        sysctlbyname("hw.model", nil, &size, nil, 0)
        var text = [CChar](repeating: 0, count: max(size, 1))
        sysctlbyname("hw.model", &text, &size, nil, 0)
        return String(decoding: text.prefix { $0 != 0 }.map { UInt8(bitPattern: $0) }, as: UTF8.self)
    }()
}

@MainActor @Observable
final class Notch {
    static let shared = Notch()
    static let key = "recordingInNotch"
    static var wanted: Bool { UserDefaults.standard.object(forKey: key) as? Bool ?? true }
    static let room = CGSize(width: 520, height: 400)

    enum Moment: Equatable { case away, count(Int, of: Int), live, saved(Double) }
    private(set) var moment = Moment.away
    private(set) var crown = Crown(kind: .none, size: CGSize(width: 0, height: 30), drop: 4, middle: 0)
    private(set) var me = false
    /// Your own picture starts open and can be folded away. The screen starts folded and opens under the pointer.
    var folded = false
    private(set) var near = false
    /// Where the black shape is inside the window. Clicks anywhere else go to whatever is behind.
    @ObservationIgnored var shape = CGRect.zero
    @ObservationIgnored private var panel: NSPanel?
    @ObservationIgnored private var leaving: Task<Void, Never>?
    @ObservationIgnored private var cooling: Task<Void, Never>?
    @ObservationIgnored private var displayID: CGDirectDisplayID?
    @ObservationIgnored private var watch: Any?

    var up: Bool { moment != .away }
    var open: Bool {
        switch moment {
        case .away: false
        case .count, .saved: true
        case .live: near || (me && !folded)
        }
    }

    func count(_ left: Int, of total: Int, displayID: CGDirectDisplayID?) { show(.count(left, of: total), displayID) }
    func live(me: Bool, displayID: CGDirectDisplayID?) {
        self.me = me
        if moment != .live { folded = false }
        show(.live, displayID ?? self.displayID)
    }
    /// The take is safe.
    func saved(_ seconds: Double) {
        guard Self.wanted, seconds.isFinite, seconds > 0 else { return }
        show(.saved(seconds), displayID)
        // Long enough for the spin and the thumbs up.
        leave(after: 3.4)
    }
    /// Waits a moment first, because a count turns into a recording and a recording into a saved take.
    func rest() { if up { leave(after: 0.35) } }

    func pointer(_ inside: Bool) {
        cooling?.cancel()
        guard inside != near else { return }
        if inside { return near = true }
        cooling = Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(280))
            if !Task.isCancelled { self?.near = false }
        }
    }

    private func show(_ next: Moment, _ id: CGDirectDisplayID?) {
        leaving?.cancel()
        let fresh = !up
        if fresh || id != displayID { displayID = id; place(); GibbonMoves.shared.load() }
        panel?.orderFrontRegardless()
        moment = next
    }
    private func leave(after wait: Double) {
        leaving?.cancel()
        leaving = Task { [weak self] in
            try? await Task.sleep(for: .seconds(wait))
            guard !Task.isCancelled, let self else { return }
            moment = .away
            GibbonMoves.shared.drop()
            // Long enough to shrink back into the notch.
            try? await Task.sleep(for: .milliseconds(450))
            guard !Task.isCancelled else { return }
            near = false
            displayID = nil
            panel?.orderOut(nil)
        }
    }
    private func place() {
        guard let screen = ActiveDisplayResolver.screen(for: displayID) ?? ActiveDisplayResolver.screen(for: ActiveDisplayResolver.activeDisplayID(preferPointer: true)) ?? NSScreen.main else { return }
        let panel = panel ?? make()
        crown = Crown.on(screen)
        panel.setFrame(CGRect(x: crown.middle - Self.room.width / 2, y: screen.frame.maxY - Self.room.height, width: Self.room.width, height: Self.room.height), display: true)
    }
    private func make() -> NSPanel {
        let panel = TopPanel(contentRect: CGRect(origin: .zero, size: Self.room), styleMask: [.borderless, .nonactivatingPanel, .fullSizeContentView], backing: .buffered, defer: false)
        panel.backgroundColor = .clear
        panel.isOpaque = false
        panel.hasShadow = false
        panel.hidesOnDeactivate = false
        panel.isReleasedWhenClosed = false
        // Above the menu bar, or the notch would grow behind it.
        panel.level = NSWindow.Level(rawValue: NSWindow.Level.statusBar.rawValue + 1)
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
        // The notch is black in light mode too.
        panel.appearance = NSAppearance(named: .darkAqua)
        PreviewWindowCaptureExclusion.shared.register(window: panel)
        let view = TopView(rootView: NotchView())
        view.sizingOptions = []
        view.frame = CGRect(origin: .zero, size: Self.room)
        panel.contentView = view
        self.panel = panel
        watch = NotificationCenter.default.addObserver(forName: NSApplication.didChangeScreenParametersNotification, object: nil, queue: .main) { _ in
            MainActor.assumeIsolated { if Notch.shared.up { Notch.shared.place() } }
        }
        return panel
    }
    #if DEBUG
        var window: NSPanel? { panel }
        func pose(_ moment: Moment, crown: Crown, me: Bool, near: Bool, folded: Bool = false) { (self.moment, self.crown, self.me, self.near, self.folded) = (moment, crown, me, near, folded) }
    #endif
}

private final class TopPanel: NSPanel {
    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
    /// macOS pushes windows down from under the menu bar. This one belongs there.
    override func constrainFrameRect(_ frame: NSRect, to screen: NSScreen?) -> NSRect { frame }
}
private final class TopView: NSHostingView<NotchView> {
    private var area: NSTrackingArea?
    /// SwiftUI's hover sleeps while another app is in front, which is all the time here.
    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        if let area { removeTrackingArea(area) }
        area = NSTrackingArea(rect: .zero, options: [.activeAlways, .inVisibleRect, .mouseMoved, .mouseEnteredAndExited], owner: self)
        addTrackingArea(area!)
    }
    private func look(_ event: NSEvent) { Notch.shared.pointer(Notch.shared.shape.insetBy(dx: -6, dy: -6).contains(convert(event.locationInWindow, from: nil))) }
    override func mouseEntered(with event: NSEvent) { super.mouseEntered(with: event); look(event) }
    override func mouseMoved(with event: NSEvent) { super.mouseMoved(with: event); look(event) }
    override func mouseExited(with event: NSEvent) { super.mouseExited(with: event); Notch.shared.pointer(false) }
    override func hitTest(_ point: NSPoint) -> NSView? { Notch.shared.shape.contains(convert(point, from: superview)) ? super.hitTest(point) : nil }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
}

/// Black, with the top corners flaring into the edge of the screen like the real one. `flare` 0 makes it a plain pill.
private struct NotchShape: Shape {
    var flare: CGFloat, round: CGFloat
    var animatableData: AnimatablePair<CGFloat, CGFloat> { get { .init(flare, round) } set { (flare, round) = (newValue.first, newValue.second) } }
    func path(in r: CGRect) -> Path {
        guard flare > 0 else { return Path(roundedRect: r, cornerRadius: min(round, r.height / 2), style: .continuous) }
        let f = flare, c = min(round, r.height / 2), a = r.minX + f, b = r.maxX - f
        var p = Path()
        p.move(to: CGPoint(x: r.minX, y: r.minY))
        p.addQuadCurve(to: CGPoint(x: a, y: r.minY + f), control: CGPoint(x: a, y: r.minY))
        p.addLine(to: CGPoint(x: a, y: r.maxY - c))
        p.addQuadCurve(to: CGPoint(x: a + c, y: r.maxY), control: CGPoint(x: a, y: r.maxY))
        p.addLine(to: CGPoint(x: b - c, y: r.maxY))
        p.addQuadCurve(to: CGPoint(x: b, y: r.maxY - c), control: CGPoint(x: b, y: r.maxY))
        p.addLine(to: CGPoint(x: b, y: r.minY + f))
        p.addQuadCurve(to: CGPoint(x: r.maxX, y: r.minY), control: CGPoint(x: b, y: r.minY))
        p.closeSubpath()
        return p
    }
}

struct NotchView: View {
    var pose: RecorderPose?
    /// For a picture of one moment.
    var at: Double?
    @State private var notch = Notch.shared
    @Environment(\.accessibilityReduceMotion) private var still
    private var now: RecorderNow { RecorderNow(pose: pose) }
    private var crown: Crown { notch.crown }
    private var flare: CGFloat { crown.kind == .notch ? 8 : 0 }
    /// Room for the time on one side and the voice on the other.
    private var wing: CGFloat { 74 }

    private var size: CGSize {
        let top = crown.size.height
        return switch notch.moment {
        case .away: CGSize(width: max(crown.size.width, 60) + flare * 2, height: crown.kind == .none ? 0 : top)
        case .count: CGSize(width: 340, height: top + 158)
        case .saved: CGSize(width: 340, height: top + 158)
        case .live where !notch.open: CGSize(width: (crown.kind == .none ? 190 : crown.size.width + wing * 2) + flare * 2, height: top)
        case .live: CGSize(width: notch.me ? 400 : 440, height: top + (notch.me ? 290 : 100))
        }
    }

    var body: some View {
        let shape = NotchShape(flare: flare, round: notch.open ? 30 : crown.kind == .notch ? 11 : 20)
        ZStack(alignment: .top) {
            shape.fill(.black)
            glow
            Group {
                switch notch.moment {
                case .away: EmptyView()
                case .count(let left, let total): count(left, total)
                case .saved(let seconds): saved(seconds)
                case .live: live
                }
            }
            .padding(.horizontal, flare).transition(.opacity)
        }
        .foregroundStyle(.white).frame(width: size.width, height: size.height).clipShape(shape)
        // On a dark wallpaper the drawn ones would vanish.
        .overlay { if crown.kind != .notch, notch.up { shape.stroke(.white.opacity(0.14), lineWidth: 0.5) } }
        .shadow(color: .black.opacity(notch.open ? 0.35 : 0), radius: 18, y: 8)
        .opacity(notch.moment == .away && crown.kind != .notch ? 0 : 1)
        .onGeometryChange(for: CGRect.self) { $0.frame(in: .named("top")) } action: { notch.shape = $0 }
        // Under the black, holding on to its edge. Never in the way of a click.
        .background(alignment: .bottomLeading) {
            if notch.moment == .live, !notch.open { visitor.offset(x: 6, y: 102) }
        }
        .padding(.top, crown.drop)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top).coordinateSpace(.named("top"))
        .animation(still ? .easeOut(duration: 0.15) : .spring(response: 0.36, dampingFraction: 0.86), value: size)
        .animation(.easeOut(duration: 0.18), value: notch.moment)
        .ignoresSafeArea()
    }

    /// Black clay on black would vanish, so a light comes up from the floor. It stays black at the top, where the notch is.
    private var glow: some View {
        let small = notch.moment == .live, on = notch.open && !(small && notch.me), pink = Color(light: 0xF0506E, dark: 0xF0506E)
        return EllipticalGradient(stops: [.init(color: Color(light: 0xFF8A6B, dark: 0xFF8A6B), location: 0), .init(color: pink.opacity(0.7), location: 0.4), .init(color: pink.opacity(0.2), location: 0.72), .init(color: .clear, location: 1)],
            center: UnitPoint(x: small ? 0.62 : 0.25, y: 1.05), startRadiusFraction: 0, endRadiusFraction: small ? 0.42 : 0.85)
            .mask(LinearGradient(stops: [.init(color: .clear, location: 0.2), .init(color: .black, location: 0.62)], startPoint: .top, endPoint: .bottom)).opacity(on ? 1 : 0).allowsHitTesting(false)
    }
    private func act(_ act: GibbonAct, _ height: CGFloat) -> some View { NotchGibbon(act: act, height: height, at: pose == nil ? nil : self.at ?? (act == .cheer ? 3 : act == .listen ? 5 : 2.2)) }

    // MARK: Three, two, one

    private func count(_ left: Int, _ total: Int) -> some View {
        HStack(spacing: 0) {
            act(.arrive, 156)
            Spacer(minLength: 0)
            Text("\(left)").font(.system(size: 64, weight: .bold, design: .rounded)).monospacedDigit().contentTransition(.numericText(countsDown: true)).animation(.snappy, value: left)
            Spacer(minLength: 0)
            Button { CaptureCountdownPresenter.shared.cancel() } label: { Label("Not yet", systemImage: "xmark").labelStyle(Stacked()) }.buttonStyle(Dip())
        }
        .padding(.trailing, 22).padding(.top, crown.size.height).frame(maxHeight: .infinity, alignment: .top)
        .accessibilityElement(children: .contain).accessibilityLabel("Recording in \(left)")
    }

    private func saved(_ seconds: Double) -> some View {
        HStack(spacing: 18) {
            act(.cheer, 156).padding(.trailing, -22)
            VStack(alignment: .leading, spacing: 2) {
                Text("Got it").font(.system(size: 26, weight: .bold)).tracking(-0.4).lineLimit(1).fixedSize()
                Text(clock(seconds)).font(.system(size: 15, weight: .medium)).monospacedDigit().foregroundStyle(.white.opacity(0.65))
            }
            Spacer()
            Image(systemName: "checkmark.circle.fill").font(.system(size: 28)).foregroundStyle(.green)
        }
        .padding(.trailing, 26).padding(.top, crown.size.height).frame(maxHeight: .infinity, alignment: .top)
    }

    // MARK: While it runs

    private var live: some View {
        VStack(spacing: 0) {
            HStack(spacing: 0) {
                time.padding(.leading, notch.open ? 18 : crown.kind == .none ? 14 : 12)
                Spacer(minLength: crown.kind == .none ? 8 : crown.size.width)
                Level(pose: pose).padding(.trailing, notch.open ? 18 : 14)
            }
            .frame(height: crown.size.height)
            if notch.open {
                if notch.me {
                    ZStack {
                        Color.white.opacity(0.08)
                        if let face = pose?.face { Color.clear.overlay { Image(nsImage: face).resizable().scaledToFill() } } else { ReelSpin(size: 30); if pose == nil { Mirror(upstairs: true) } }
                    }
                    .frame(height: 204).clipShape(.rect(cornerRadius: 20)).padding(.horizontal, 10).padding(.top, 6).padding(.bottom, 4).accessibilityHidden(true)
                }
                keys.frame(height: notch.me ? 76 : 100)
            }
        }
    }
    @ViewBuilder private var visitor: some View {
        if let pose { if pose.state == .paused { act(.doze, 104) } } else { NotchVisitor(paused: now.paused, time: { now.time }) }
    }
    private var time: some View {
        HStack(spacing: 7) {
            if let busy = now.busy {
                ReelSpin(size: 14)
                if notch.open { Text(busy).font(.system(size: 13, weight: .semibold)).lineLimit(1) }
            } else {
                if now.paused { Image(systemName: "pause.fill").font(.system(size: 10, weight: .bold)).foregroundStyle(.white.opacity(0.7)) } else { Circle().fill(Color(nsColor: .systemRed)).frame(width: 8, height: 8) }
                TimelineView(.periodic(from: .now, by: 0.5)) { _ in Text(clock(now.time)).font(.system(size: 13, weight: .semibold)).monospacedDigit().lineLimit(1).fixedSize() }
            }
        }
        .accessibilityElement(children: .combine)
    }
    private var keys: some View {
        HStack(spacing: 4) {
            key("Throw away", "trash.fill") { now.toss() }
            key("Start over", "arrow.counterclockwise") { now.again() }
            key(now.paused ? "Go on" : "Pause", now.paused ? "play.fill" : "pause.fill") { now.pause() }
            if notch.me { key("Hide me", "chevron.up", always: true) { notch.folded = true; notch.pointer(false) } }
            Spacer(minLength: 4)
            // When it's only you on the card, you're the show.
            if !notch.me { act(now.paused ? .doze : .listen, 98).padding(.horizontal, -8).frame(maxHeight: .infinity, alignment: .top); Spacer(minLength: 4) }
            Button { now.stop() } label: {
                Label("Stop", systemImage: "stop.fill").font(.system(size: 15, weight: .bold)).lineLimit(1).fixedSize().padding(.horizontal, 18).frame(height: 44).background(Color(nsColor: .systemRed), in: .capsule).contentShape(.capsule)
            }
            // A camera that is still waking can be called off. Saving cannot.
            .buttonStyle(Dip()).disabled(now.busy != nil && !now.waking).opacity(now.busy != nil && !now.waking ? 0.4 : 1)
        }
        .padding(.horizontal, 14)
    }
    private func key(_ name: String, _ icon: String, always: Bool = false, act: @escaping () -> Void) -> some View {
        Button(action: act) { Label(name, systemImage: icon).labelStyle(Stacked()) }
            .buttonStyle(Dip()).disabled(now.busy != nil && !always).opacity(now.busy != nil && !always ? 0.4 : 1)
    }
}

private struct Stacked: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        VStack(spacing: 5) {
            configuration.icon.font(.system(size: 15, weight: .semibold)).frame(height: 18)
            configuration.title.font(.system(size: 10, weight: .medium)).foregroundStyle(.white.opacity(0.65)).lineLimit(1).fixedSize()
        }
        .frame(width: 58, height: 50).contentShape(.rect)
    }
}
