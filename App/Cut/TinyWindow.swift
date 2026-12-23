//  TinyWindow.swift
//  The whole product after you stop talking: pick an edit, watch it turn up, take the film.

import AVKit
import SwiftUI

@MainActor
final class TinyWindow {
    static let shared = TinyWindow()
    private var panel: NSPanel?
    private(set) var cutter: Cutter?

    func show(_ session: RecordingSession) {
        if case .working = cutter?.stage { return NSSound.beep() }
        let cutter = Cutter(take: Take(session: session))
        cutter.recall()
        self.cutter = cutter
        cutter.ended = { [weak self] in self?.panel?.orderFrontRegardless() }
        let panel = panel ?? makePanel()
        let host = NSHostingView(rootView: TinyView(cutter: cutter, close: { [weak self] in self?.hide() }))
        host.sizingOptions = [.preferredContentSize]
        panel.contentView = host
        host.layoutSubtreeIfNeeded()
        panel.setContentSize(host.fittingSize)
        if !panel.isVisible, let area = (NSScreen.screens.first { $0.frame.contains(NSEvent.mouseLocation) } ?? NSScreen.main)?.visibleFrame {
            panel.setFrameTopLeftPoint(NSPoint(x: area.maxX - panel.frame.width - 20, y: area.maxY - 14))
        }
        panel.orderFrontRegardless()
        self.panel = panel
        PreviewWindowCaptureExclusion.shared.register(window: panel)
    }

    func hide() { panel?.orderOut(nil) }

    private func makePanel() -> NSPanel {
        let panel = KeyPanel(contentRect: .zero, styleMask: [.titled, .fullSizeContentView, .nonactivatingPanel], backing: .buffered, defer: false)
        panel.titleVisibility = .hidden
        panel.titlebarAppearsTransparent = true
        panel.isMovableByWindowBackground = true
        for button in [NSWindow.ButtonType.closeButton, .miniaturizeButton, .zoomButton] { panel.standardWindowButton(button)?.isHidden = true }
        panel.level = .floating
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        panel.isReleasedWhenClosed = false
        panel.hidesOnDeactivate = false
        return panel
    }
}

private final class KeyPanel: NSPanel { override var canBecomeKey: Bool { true } }

struct TinyView: View {
    @Bindable var cutter: Cutter
    let close: () -> Void
    @State private var length = ""
    private var engine: Engine { cutter.engine }
    @State private var asking = false
    @State private var command = Engine.command
    @State private var naming = false
    @State var shelf = StylePicker.Shelf.looks

    init(cutter: Cutter, close: @escaping () -> Void, shelf: StylePicker.Shelf = .looks) {
        self.cutter = cutter
        self.close = close
        _shelf = State(initialValue: shelf)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text(title).font(.sloosh(17, .semibold)).tracking(-0.3)
                Spacer()
                Button(action: close) {
                    Image(systemName: "xmark").font(.system(size: 11, weight: .bold)).frame(width: 26, height: 26).background(
                        Sloosh.quiet, in: .circle
                    ).contentShape(.circle)
                }
                .buttonStyle(.plain).foregroundStyle(Sloosh.soft).accessibilityLabel("Close")
            }
            switch cutter.stage {
            case .choosing: choosing
            case .working(let text, let value): WorkingView(cutter: cutter, text: text, value: value)
            case .done(let url): DoneView(cutter: cutter, url: url)
            case .failed(let text): failed(text)
            case .needsSignIn(let engine): signIn(engine)
            case .signingIn(let engine):
                waiting(
                    engine == .claudeApp
                        ? "Press Install in Claude. Gibbon notices by itself and gets going."
                        : engine == .chatgptApp
                            ? "Gibbon is in ChatGPT's settings now. Quit ChatGPT, open it again, and Gibbon gets going by itself."
                            : "Finish signing in to \(engine.name) in your browser. Gibbon notices by itself and gets going.")
            case .needsSloosh(let engine): sloosh(engine)
            case .connecting: waiting("Say yes to Sloosh in your browser. Gibbon notices by itself and gets going.")
            }
        }
        .foregroundStyle(Sloosh.words).padding(18).frame(width: 432).background(Sloosh.ground).ignoresSafeArea()
        .task {
            if let seconds = try? await cutter.take.duration() {
                length = seconds < 60 ? "\(Int(seconds)) sec" : String(format: "%d:%02d", Int(seconds) / 60, Int(seconds) % 60)
            }
        }
    }

    /// Gibbon has asked and the chat has not picked it up yet.
    private var atDesk: Bool { cutter.waitsForChat }
    private var title: String {
        switch cutter.stage {
        case .choosing: length.isEmpty ? "Nice take" : "Nice take, \(length)"
        case .working: atDesk ? "Over to \(engine.name)" : "Gibbon is on it"
        case .done: "Ta-da"
        case .failed: "Gibbon slipped"
        case .needsSignIn: "Who should draw it?"
        case .signingIn(let engine): "Waiting for \(engine.name)"
        case .needsSloosh, .connecting: "Hand Gibbon a paintbrush"
        }
    }

    private var choosing: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                ForEach(EditKind.allCases) { kind in
                    EditCard(kind: kind, chosen: cutter.kind == kind) {
                        cutter.kind = kind
                        if kind == .immersive, cutter.depth == .ready { cutter.depth = .mix }
                    }
                }
            }
            Text(help).font(.sloosh(13)).foregroundStyle(Sloosh.soft).fixedSize(horizontal: false, vertical: true)
            StylePicker(cutter: cutter, shelf: $shelf)
            if asking {
                TextField("Anything Gibbon should know?", text: $cutter.wish, axis: .vertical).textFieldStyle(.plain).font(.sloosh(13)).lineLimit(
                    1...3
                ).padding(10).background(Sloosh.card, in: .rect(cornerRadius: 10)).overlay {
                    RoundedRectangle(cornerRadius: 10).strokeBorder(Sloosh.line)
                }
            }
            if naming {
                VStack(alignment: .leading, spacing: 6) {
                    TextField("my-agent --print", text: $command).textFieldStyle(.plain).font(.system(size: 12, design: .monospaced)).padding(10)
                        .background(Sloosh.card, in: .rect(cornerRadius: 10)).overlay { RoundedRectangle(cornerRadius: 10).strokeBorder(Sloosh.line) }
                        .onSubmit(keep)
                    Text("Any command that reads a question and prints an answer. Press return to keep it.").font(.sloosh(12)).foregroundStyle(
                        Sloosh.soft)
                }
            }
            options
            HStack(spacing: 8) {
                Pill(title: cutter.shape.name, icon: cutter.shape == .tall ? "rectangle.portrait" : cutter.shape == .square ? "square" : "rectangle")
                {
                    ForEach(FilmShape.allCases) { shape in Button("\(shape.name), \(shape.rawValue)") { cutter.shape = shape } }
                    Divider()
                    Toggle("Save in 4K", isOn: Binding(get: { cutter.pixels > 1920 }, set: { cutter.pixels = $0 ? 3840 : 1920 }))
                }
                if cutter.kind != .quick { agents }
                Spacer()
                Button("Make it", systemImage: "scissors") {
                    cutter.remember()
                    cutter.start()
                }.buttonStyle(Keycap(tone: .yellow, tall: true)).keyboardShortcut(.defaultAction)
            }
        }
    }

    @ViewBuilder private var options: some View {
        if cutter.kind == .quick {
            Pill(title: cutter.quickSeconds == 0 ? "Keep all the good bits" : "Best \(cutter.quickSeconds) seconds", icon: "timer") {
                Button("Keep all the good bits") { cutter.quickSeconds = 0 }
                ForEach([15, 30, 60, 90], id: \.self) { n in Button("Best \(n) seconds") { cutter.quickSeconds = n } }
            }
        } else {
            HStack(spacing: 6) {
                Pill(title: cutter.depth.name, icon: "cube") {
                    ForEach(Depth.allCases.filter { $0 != .ready || cutter.kind == .agentic }) { depth in
                        Button(depth == .ready ? "Ready-made scenes, fastest" : depth.name) { cutter.depth = depth }
                    }
                }.help("How deep the new scenes look")
                Pill(title: "\(cutter.seconds) sec", icon: "timer") {
                    ForEach([20, 30, 45, 60, 90], id: \.self) { n in Button("About \(n) seconds") { cutter.seconds = n } }
                }
                if cutter.kind == .immersive {
                    Pill(title: "\(cutter.clips.name), up to \(cutter.credits)", icon: "film") {
                        Section("Who films it") {
                            ForEach(ClipModel.allCases) { model in
                                Button("\(model.name), about \(model.perSecond.formatted()) credits a second") { cutter.clips = model }
                            }
                        }
                        Section("Spend at most") {
                            ForEach([10, 20, 40, 80, 150], id: \.self) { amount in Button("\(amount) credits") { cutter.credits = amount } }
                        }
                    }.help("\(engine.name) is told to stay under \(cutter.credits) credits. Your daily limit in Sloosh is what holds.")
                }
                if cutter.kind == .agentic {
                    Button {
                        asking.toggle()
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: "text.bubble").font(.system(size: 11, weight: .medium))
                            Text("Add a note").font(.sloosh(13, .medium))
                        }.padding(.horizontal, 10).frame(height: 28).background(Sloosh.quiet, in: .rect(cornerRadius: 10)).contentShape(.rect)
                    }.buttonStyle(.plain)
                }
            }
        }
    }

    private var agents: some View {
        Pill(title: engine.name, icon: "sparkle") {
            ForEach([Engine.claudeApp, .chatgptApp]) { choice in Button("\(choice.name) app") { pick(choice) } }
            Divider()
            ForEach([Engine.claude, .codex]) { choice in Button("\(choice.name), in the background") { pick(choice) } }
            if !Engine.command.isEmpty { Button("Your agent") { pick(.other) } }
            Divider()
            Button("Use another agent…") { naming = true }
        }
    }
    private func pick(_ choice: Engine) {
        cutter.engine = choice
        Engine.preferred = choice
    }
    private func keep() {
        Engine.command = command
        naming = false
        pick(command.isEmpty ? .claudeApp : .other)
    }

    private var help: String {
        switch cutter.kind {
        case .quick: "Ums out, zooms in, captions on. It all happens on this Mac."
        case .agentic: "\(engine.name) takes the scissors and draws new scenes in 2D and 3D, on your own plan."
        case .immersive: "All of Agentic, plus brand new pictures and clips from \(cutter.clips.name)."
        }
    }

    /// Both doors at once. Picking one opens its own sign-in, and the film starts by itself afterwards.
    private func signIn(_ engine: Engine) -> some View {
        let other = !engine.isApp
        let chat = engine == .codex || engine == .chatgptApp
        return VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 16) {
                GibbonDisc(pose: "camera", size: 112)
                Text(
                    other
                        ? "Pick the one you already have. Your own plan does the drawing. Gibbon never sees a password."
                        : "Pick the chat you already use. Add Gibbon to it once, and from then on you just ask. No new account, no password."
                ).font(.sloosh(14)).foregroundStyle(Sloosh.soft).fixedSize(horizontal: false, vertical: true)
            }
            HStack(spacing: 8) {
                Button("Go back", systemImage: "arrow.left") { cutter.chooseAgain() }.buttonStyle(Keycap(tall: true))
                Spacer()
                Button("Use ChatGPT", systemImage: "bubble.left.fill") { cutter.signIn(other ? .codex : .chatgptApp) }.buttonStyle(
                    Keycap(tone: chat ? .yellow : .plain, tall: true))
                Button("Use Claude", systemImage: "sparkle") { cutter.signIn(other ? .claude : .claudeApp) }.buttonStyle(
                    Keycap(tone: chat ? .plain : .yellow, tall: true))
            }
        }
    }

    private func waiting(_ text: String) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            ZStack(alignment: .top) {
                RoundedRectangle(cornerRadius: 16).fill(Sloosh.yellow)
                HangingGibbon(height: 150)
            }.frame(height: 176).clipShape(.rect(cornerRadius: 16))
            Text(text).font(.sloosh(14)).foregroundStyle(Sloosh.soft).fixedSize(horizontal: false, vertical: true)
            HStack {
                Spacer()
                Button("Never mind", systemImage: "xmark") { cutter.cancel() }.buttonStyle(Keycap())
            }
        }
    }

    private func sloosh(_ engine: Engine) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 16) {
                GibbonDisc(pose: "film", size: 112)
                Text(
                    "\(engine.name) needs your Sloosh account to make pictures and clips. Set a daily limit in Sloosh first, so nobody goes bananas."
                ).font(.sloosh(14)).foregroundStyle(Sloosh.soft).fixedSize(horizontal: false, vertical: true)
            }
            HStack {
                Button("Go back", systemImage: "arrow.left") { cutter.chooseAgain() }.buttonStyle(Keycap(tall: true))
                Spacer()
                Button("Connect Sloosh", systemImage: "link") { cutter.connectSloosh(engine) }.buttonStyle(Keycap(tone: .yellow, tall: true))
            }
        }
    }

    private func failed(_ text: String) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 16) {
                GibbonDisc(pose: "sit", size: 96)
                Text(text).font(.sloosh(14)).textSelection(.enabled).fixedSize(horizontal: false, vertical: true)
            }
            HStack(spacing: 8) {
                Button("Edit by hand", systemImage: "slider.horizontal.3") { RecordingProjectOpener.shared.open(cutter.take.session) }.buttonStyle(
                    Keycap(tall: true))
                Spacer()
                Button("Go back", systemImage: "arrow.left") { cutter.chooseAgain() }.buttonStyle(Keycap(tall: true))
                Button("Try again", systemImage: "arrow.clockwise") { cutter.start() }.buttonStyle(Keycap(tone: .yellow, tall: true))
            }
        }
    }
}

/// Quick, Agentic, Immersive: the same three seconds, edited three ways.
private struct EditCard: View {
    let kind: EditKind, chosen: Bool, pick: () -> Void
    @State private var over = false
    var body: some View {
        Button(action: pick) {
            VStack(spacing: 0) {
                Thumb(source: Thumb.shipped("edits", kind.rawValue), playing: over || chosen).aspectRatio(16 / 9, contentMode: .fit)
                Text(kind.name).font(.sloosh(14, .semibold)).foregroundStyle(chosen ? Sloosh.ink : Sloosh.words).frame(maxWidth: .infinity).frame(
                    height: 32
                ).background(chosen ? Sloosh.yellow : Sloosh.card)
            }
            .clipShape(.rect(cornerRadius: 12)).overlay {
                RoundedRectangle(cornerRadius: 12).strokeBorder(chosen ? Sloosh.ring : Sloosh.line, lineWidth: chosen ? 2.5 : 1)
            }.contentShape(.rect)
        }
        .buttonStyle(.plain).onHover { over = $0 }.accessibilityLabel(kind.name).accessibilityAddTraits(chosen ? .isSelected : [])
    }
}

/// Waiting, made worth looking at: what is happening, what was sent, and the film turning up picture by picture.
private struct WorkingView: View {
    let cutter: Cutter, text: String, value: Double?

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            ZStack(alignment: .topLeading) {
                RoundedRectangle(cornerRadius: 16).fill(Sloosh.yellow)
                HangingGibbon(height: 134).padding(.leading, 26)
                VStack(alignment: .leading, spacing: 4) {
                    Text(text).font(.sloosh(17, .semibold)).tracking(-0.3).fixedSize(horizontal: false, vertical: true)
                    TimelineView(.periodic(from: cutter.began, by: 1)) { now in
                        let s = max(0, Int(now.date.timeIntervalSince(cutter.began)))
                        Text(String(format: "%d:%02d so far", s / 60, s % 60)).font(.sloosh(13)).monospacedDigit().opacity(0.72)
                    }
                    Spacer(minLength: 0)
                    Bar(value: value).frame(height: 8)
                }
                .foregroundStyle(Sloosh.ink).padding(16).padding(.leading, 112).frame(height: 132)
            }
            .frame(height: 132).clipShape(.rect(cornerRadius: 16))
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: tall ? 6 : 4), spacing: 6) {
                ForEach(cutter.drafts.prefix(tall ? 12 : 16)) { draft in
                    Color.clear.aspectRatio(tall ? 9 / 16 : 16 / 9, contentMode: .fit).overlay {
                        Image(decorative: draft.picture, scale: 1).resizable().scaledToFill()
                    }.clipShape(.rect(cornerRadius: 7)).transition(.scale(scale: 0.9).combined(with: .opacity))
                }
                ForEach(0..<max(0, (tall ? 6 : 8) - cutter.drafts.count), id: \.self) { _ in
                    RoundedRectangle(cornerRadius: 7).fill(Sloosh.quiet).aspectRatio(tall ? 9 / 16 : 16 / 9, contentMode: .fit)
                }
            }
            .animation(.easeOut(duration: 0.25), value: cutter.drafts.count)
            Text(
                cutter.drafts.isEmpty ? "Rough little previews land here as they're ready." : "Rough drafts for now. The real ones are much sharper."
            ).font(.sloosh(13)).foregroundStyle(Sloosh.words)
            if !cutter.sent.isEmpty {
                Text("Sent to \(cutter.engine.name): \(cutter.sent.formatted(.list(type: .and))). The video itself stays here.").font(.sloosh(12))
                    .foregroundStyle(Sloosh.soft).fixedSize(horizontal: false, vertical: true)
            }
            if cutter.waitsForChat {
                HStack(spacing: 10) {
                    Text("Press send in \(cutter.engine.name): \u{201C}\(Engine.line)\u{201D}").font(.sloosh(14, .semibold)).fixedSize(
                        horizontal: false, vertical: true)
                    Spacer()
                    Button("Open \(cutter.engine.name)", systemImage: "arrow.up.right") { cutter.engine.openChat() }.buttonStyle(
                        Keycap(tone: .yellow))
                }
            }
            HStack {
                Text("Close this if you like. Gibbon will come and find you.").font(.sloosh(12)).foregroundStyle(Sloosh.soft)
                Spacer()
                Button("Stop", systemImage: "stop.fill") { cutter.cancel() }.buttonStyle(Keycap())
            }
        }
    }
    private var tall: Bool { cutter.shape == .tall }

    private struct Bar: View {
        let value: Double?
        @Environment(\.accessibilityReduceMotion) private var still
        var body: some View {
            GeometryReader { room in
                ZStack(alignment: .leading) {
                    Capsule().fill(Sloosh.ink.opacity(0.14))
                    if let value {
                        Capsule().fill(Sloosh.ink).frame(width: max(8, room.size.width * value))
                    } else {
                        TimelineView(.animation(minimumInterval: 1 / 30, paused: still)) { now in
                            let t = (sin(now.date.timeIntervalSinceReferenceDate * 1.9) + 1) / 2
                            Capsule().fill(Sloosh.ink).frame(width: room.size.width * 0.28).offset(x: room.size.width * 0.72 * t)
                        }
                    }
                }
            }
        }
    }
}

/// AppKit's player. SwiftUI's own VideoPlayer cannot load when the app is built without Xcode.
private struct PlayerView: NSViewRepresentable {
    let player: AVPlayer?
    func makeNSView(context: Context) -> AVPlayerView {
        let view = AVPlayerView()
        view.controlsStyle = .inline
        view.videoGravity = .resizeAspect
        return view
    }
    func updateNSView(_ view: AVPlayerView, context: Context) { if view.player !== player { view.player = player } }
}

private struct DoneView: View {
    let cutter: Cutter, url: URL
    @State private var player: AVPlayer?
    @State private var message = ""
    @State private var sending = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            PlayerView(player: player)
                .aspectRatio(cutter.shape == .tall ? 9 / 12 : cutter.shape == .square ? 1 : 16 / 9, contentMode: .fit).clipShape(
                    .rect(cornerRadius: 14)
                )
                .onDrag { NSItemProvider(contentsOf: url) ?? NSItemProvider() }
            if !message.isEmpty { Text(message).font(.sloosh(13)).foregroundStyle(Sloosh.soft).fixedSize(horizontal: false, vertical: true) }
            HStack(spacing: 8) {
                Button("Restyle", systemImage: "paintpalette") {
                    player?.pause()
                    cutter.chooseAgain()
                }.buttonStyle(Keycap(tall: true))
                Button("Edit", systemImage: "slider.horizontal.3") { RecordingProjectOpener.shared.open(cutter.take.session) }.buttonStyle(
                    Keycap(tall: true)
                ).help("Edit the recording by hand")
                Spacer()
                Button(sending ? "Sending" : "Link", systemImage: "link") { link() }.buttonStyle(Keycap(tall: true)).help(
                    "Put it on your own storage and copy the link"
                ).disabled(sending)
                Button("Save", systemImage: "arrow.down.to.line") { save() }.buttonStyle(Keycap(tone: .yellow, tall: true)).keyboardShortcut(
                    .defaultAction)
            }
        }
        .onAppear {
            message = cutter.slooshNote.isEmpty && cutter.kind == .quick ? cutter.note : cutter.slooshNote
            player = AVPlayer(url: url)
            player?.play()
        }
        .onDisappear { player?.pause() }
    }

    private func save() {
        let folder = FileManager.default.urls(for: .downloadsDirectory, in: .userDomainMask)[0]
        let stem = "Gibbon \(Date().formatted(.iso8601.year().month().day())) \(url.deletingPathExtension().lastPathComponent)"
        var to = folder.appendingPathComponent(stem + ".mp4")
        var n = 2
        while FileManager.default.fileExists(atPath: to.path) {
            to = folder.appendingPathComponent("\(stem) \(n).mp4")
            n += 1
        }
        do {
            try FileManager.default.copyItem(at: url, to: to)
            NSWorkspace.shared.activateFileViewerSelecting([to])
            message = "It's in your Downloads."
        } catch { message = error.localizedDescription }
    }

    /// Links live on the person's own storage. Nothing leaves the Mac until they press this and have set that up.
    private func link() {
        guard CloudUploader.shared.isConfigured else {
            message = "Links need a home first. Connect your own Cloudflare storage once, in Settings."
            SettingsWindowController.show(tab: .cloud)
            return
        }
        sending = true
        message = ""
        Task {
            do {
                // Sent from its own folder, so the uploader ships this film and not the raw recording beside it.
                let folder = Brand.temporary("link")
                try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
                let copy = folder.appendingPathComponent(url.lastPathComponent)
                try FileManager.default.copyItem(at: url, to: copy)
                let result = try await CloudUploader.shared.upload(itemID: UUID(), fileURL: copy)
                NSPasteboard.general.clearContents()
                NSPasteboard.general.setString(result.url, forType: .string)
                message = "Link copied. Anyone who has it can watch."
            } catch { message = "The link was not made. \(error.localizedDescription)" }
            sending = false
        }
    }
}
