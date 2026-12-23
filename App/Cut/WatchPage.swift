//  WatchPage.swift
//  One recording: watch it, share it, see what is in it. No timeline and no tools until someone asks.

import AVFoundation
import SwiftUI
import UniformTypeIdentifiers

struct WatchPage: View {
    let item: CaptureLibraryItem, home: Home
    @State private var screening = Screening()
    @State private var talk: Talk?
    @State private var listening = true
    @State private var trouble = ""
    @State private var asking = false
    @State private var small: CGImage?
    @State private var reading = false
    @Environment(\.accessibilityReduceMotion) private var still

    private var session: RecordingSession? { item.session }
    private var films: [URL] { home.films[item.id] ?? [] }
    private var file: URL { home.film ?? item.fileURL }
    private var cutter: Cutter? { TinyWindow.shared.cutter.flatMap { Home.id($0.take.session) == item.id ? $0 : nil } }

    var body: some View {
        GeometryReader { room in
            let wide = room.size.width - 64
            ZStack {
                ScrollView {
                    VStack(alignment: .leading, spacing: 22) {
                        Theatre(screening: screening, chapters: home.film == nil ? talk?.chapters ?? [] : [])
                            .frame(width: wide, height: max(260, min(wide / max(screening.shape, 1), room.size.height - 236)))
                            .padding(.top, 4)
                        VStack(alignment: .leading, spacing: 16) {
                            ViewThatFits(in: .horizontal) {
                                HStack(alignment: .top, spacing: 20) {
                                    name
                                    Spacer(minLength: 20)
                                    ShareBar(item: item, home: home, file: file)
                                }
                                VStack(alignment: .leading, spacing: 14) {
                                    name
                                    ShareBar(item: item, home: home, file: file)
                                }
                            }
                            if session != nil { versions }
                        }
                        inside.padding(.top, 14)
                    }
                    .padding(.horizontal, 32).padding(.bottom, 60)
                }
                if home.making, let cutter {
                    MakePage(cutter: cutter, item: item, close: { home.making = false }).transition(.opacity)
                }
            }
            .frame(width: room.size.width, height: room.size.height)
        }
        .background { Backdrop(picture: small) }
        .animation(.easeOut(duration: 0.2), value: home.making)
        .onChange(of: file, initial: true) { old, now in
            let camera = home.film == nil ? session.flatMap { Take(session: $0).isCamera ? nil : Take(session: $0) } : nil
            screening.load(now, face: camera?.camera, lead: camera?.cameraLead ?? 0, playing: old != now)
        }
        .onChange(of: home.making) { _, now in if now { screening.pause() } }
        .onDisappear { screening.close() }
        .focusable().focusEffectDisabled()
        .onKeyPress(.space) {
            screening.toggle()
            return .handled
        }
        .onKeyPress(.leftArrow) {
            screening.jump(to: screening.time - 5)
            return .handled
        }
        .onKeyPress(.rightArrow) {
            screening.jump(to: screening.time + 5)
            return .handled
        }
        .task {
            small = await CaptureLibraryThumbnails.shared.image(for: item)
            await listen()
        }
    }

    private var name: some View {
        VStack(alignment: .leading, spacing: 3) {
            NameField(item: item).frame(minWidth: 180, alignment: .leading)
            Text([item.ago, home.folder(holding: item.id)?.name].compactMap { $0 }.joined(separator: ", in ")).font(.system(size: 14)).foregroundStyle(.secondary)
        }
    }

    // MARK: Films

    private var versions: some View {
        VStack(alignment: .leading, spacing: 10) {
            row
            if let cutter, case .done(let made) = cutter.stage, made == home.film, !cutter.note.isEmpty {
                Text(cutter.note).font(.system(size: 13)).foregroundStyle(.secondary)
            }
        }
    }
    private var row: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 6) {
                if !films.isEmpty {
                    chip("Recording", "record.circle", home.film == nil) { home.watch(nil) }
                    ForEach(films, id: \.self) { film in chip(filmName(film), "film", home.film == film) { home.watch(film) } }
                }
                if let cutter, case .working = cutter.stage {
                    Button { home.making = true } label: {
                        HStack(spacing: 7) {
                            ProgressView().controlSize(.mini)
                            Text("Gibbon is on it")
                        }
                    }.buttonStyle(.glass)
                } else {
                    chip(films.isEmpty ? "Make a film" : "New film", "wand.and.stars", false) { if let session { TinyWindow.shared.show(session) } }
                        .disabled(TinyWindow.shared.isBusy).help(TinyWindow.shared.isBusy ? "Gibbon makes one film at a time. This one is next." : "")
                }
            }
        }
        .scrollIndicators(.never).scrollClipDisabled().controlSize(.large).font(.system(size: 14, weight: .medium))
    }
    @ViewBuilder private func chip(_ text: String, _ icon: String, _ picked: Bool, act: @escaping () -> Void) -> some View {
        if picked { Button(text, systemImage: "checkmark", action: act).buttonStyle(.glassProminent).accessibilityAddTraits(.isSelected) } else {
            Button(text, systemImage: icon, action: act).buttonStyle(.glass)
        }
    }

    // MARK: What is in it

    @ViewBuilder private var inside: some View {
        if let talk, !talk.lines.isEmpty {
            VStack(alignment: .leading, spacing: 26) {
                if !talk.summary.isEmpty {
                    Text(talk.summary).font(.system(size: 20, weight: .medium)).tracking(-0.3).lineSpacing(4).frame(maxWidth: 720, alignment: .leading).textSelection(
                        .enabled)
                } else if let agent = Talk.agent, session != nil {
                    HStack(spacing: 10) {
                        Button { sum(agent, talk) } label: {
                            HStack(spacing: 7) {
                                if asking { ProgressView().controlSize(.mini) } else { Image(systemName: "text.append") }
                                Text(asking ? "\(agent.name) is reading" : "Sum it up")
                            }
                        }.buttonStyle(.glass).controlSize(.large).disabled(asking)
                        Text("Sends just the words to \(agent.name), for a summary and better chapter names.").font(.system(size: 13)).foregroundStyle(.secondary)
                    }
                }
                if !trouble.isEmpty { Text(trouble).font(.system(size: 13)).foregroundStyle(.secondary) }
                if !talk.chapters.isEmpty {
                    VStack(alignment: .leading, spacing: 2) {
                        heading("Chapters")
                        ForEach(talk.chapters) { chapter in
                            Moment(at: chapter.at, text: chapter.title, bold: true, here: home.film == nil && talk.chapter(at: screening.time) == chapter) {
                                go(chapter.at)
                            }
                        }
                    }
                }
                VStack(alignment: .leading, spacing: 2) {
                    HStack {
                        heading("Every word")
                        Spacer()
                        Button("Copy it all", systemImage: "doc.on.doc") {
                            NSPasteboard.general.clearContents()
                            NSPasteboard.general.setString(talk.lines.map(\.text).joined(separator: " "), forType: .string)
                        }.buttonStyle(.plain).font(.system(size: 13, weight: .medium)).foregroundStyle(.secondary)
                    }
                    ForEach(reading ? talk.lines : Array(talk.lines.prefix(6))) { line in
                        Moment(at: line.at, text: line.text, bold: false, here: home.film == nil && screening.time >= line.at && screening.time < line.end) {
                            go(line.at)
                        }
                    }
                    if !reading, talk.lines.count > 6 {
                        Button("Read the rest", systemImage: "chevron.down") { reading = true }.buttonStyle(.plain).font(.system(size: 14, weight: .medium)).padding(
                            10
                        ).contentShape(.rect)
                    }
                }
            }
        } else if listening {
            HStack(spacing: 9) {
                ProgressView().controlSize(.small)
                Text("Gibbon is listening to it").font(.system(size: 14)).foregroundStyle(.secondary)
            }
        } else {
            Text(trouble.isEmpty ? "Nobody talks in this one." : trouble).font(.system(size: 14)).foregroundStyle(.secondary)
        }
    }
    private func heading(_ text: String) -> some View { Text(text).font(.system(size: 22, weight: .bold)).tracking(-0.4).padding(.bottom, 6) }

    /// The words belong to the whole recording, so a click while a film is on goes back to it.
    private func go(_ time: Double) {
        if home.film != nil {
            screening.start = time
            home.watch(nil)
        } else {
            screening.jump(to: time)
            screening.play()
        }
    }

    private func listen() async {
        defer { listening = false }
        guard let session else { return }
        let take = Take(session: session)
        do {
            var made = Talk(words: try await take.words(), length: item.duration ?? 0)
            if let notes = Talk.saved(take) {
                made.summary = notes.summary
                if !notes.chapters.isEmpty { made.chapters = notes.chapters }
            }
            talk = made
        } catch is CancellationError {} catch { trouble = "Gibbon could not hear the words. \(error.localizedDescription)" }
    }

    private func sum(_ agent: Engine, _ talk: Talk) {
        guard let session else { return }
        asking = true
        trouble = ""
        Task {
            do {
                let notes = try await Talk.ask(agent, Take(session: session), lines: talk.lines, length: item.duration ?? 0)
                self.talk?.summary = notes.summary
                if !notes.chapters.isEmpty { self.talk?.chapters = notes.chapters }
            } catch { trouble = error.localizedDescription }
            asking = false
        }
    }
}

private struct Moment: View {
    let at: Double, text: String, bold: Bool, here: Bool
    let act: () -> Void
    @State private var over = false
    var body: some View {
        Button(action: act) {
            HStack(alignment: .firstTextBaseline, spacing: 14) {
                Text(clock(at)).monospacedDigit().foregroundStyle(here ? AnyShapeStyle(.tint) : AnyShapeStyle(.secondary)).frame(width: 46, alignment: .trailing)
                Text(text).fontWeight(bold ? .semibold : .regular).multilineTextAlignment(.leading)
                    .lineSpacing(3).frame(maxWidth: 680, alignment: .leading)
                Spacer(minLength: 0)
            }
            .font(.system(size: bold ? 17 : 15)).padding(.vertical, 9).padding(.trailing, 12)
            .background(.primary.opacity(here ? 0.12 : over ? 0.06 : 0), in: .rect(cornerRadius: 10)).contentShape(.rect)
        }
        .buttonStyle(.plain).onHover { over = $0 }.padding(.leading, -8)
    }
}

/// Click the name to change it.
private struct NameField: View {
    let item: CaptureLibraryItem
    @State private var text = ""
    @FocusState private var typing: Bool
    var body: some View {
        TextField("Name", text: $text).textFieldStyle(.plain).font(.system(size: 30, weight: .bold)).tracking(-0.8).focused($typing).onSubmit { typing = false }
            .onChange(of: item.title, initial: true) { _, now in text = now }
            .onChange(of: typing) { _, now in
                guard !now, text != item.title else { return }
                let model = CaptureLibraryModel.shared
                model.renamingItem = item
                model.renameText = text
                model.rename()
                model.renamingItem = nil
                if text.trimmingCharacters(in: .whitespaces).isEmpty { text = item.title }
            }
            .help("Click to rename")
    }
}

// MARK: - Sharing

struct ShareBar: View {
    let item: CaptureLibraryItem, home: Home, file: URL
    @State private var busy = ""
    @State private var said = ""
    @State private var anchor = NSView()
    @State private var cloud = CloudUploader.shared
    @State private var model = CaptureLibraryModel.shared

    var body: some View {
        VStack(alignment: .trailing, spacing: 6) {
            GlassEffectContainer(spacing: 8) { HStack(spacing: 8) {
                Menu {
                    if cloud.isConfigured { Button(item.isVideo ? "Copy the video" : "Copy the picture") { copy() } }
                    ItemMenu(item: item, home: home, model: model)
                } label: {
                    Image(systemName: "ellipsis").font(.system(size: 16, weight: .bold)).frame(width: 22, height: 28).accessibilityLabel("More")
                }
                .menuStyle(.button).buttonStyle(.glass).buttonBorderShape(.circle).menuIndicator(.hidden).fixedSize()
                big("Save", "arrow.down.to.line") { save() }.keyboardShortcut("s")
                big("Share", "square.and.arrow.up") { send() }.background(Anchor(view: anchor))
                if !cloud.isConfigured { big("Get a link", "link") { SettingsWindowController.show(tab: .cloud) }.help("Links need a place online. Set yours up once.") }
                if cloud.isConfigured {
                    big("Copy link", "link", main: true) { link() }.keyboardShortcut("c", modifiers: [.command, .shift])
                } else {
                    big(item.isVideo ? "Copy video" : "Copy", "doc.on.doc", main: true) { copy() }.keyboardShortcut("c", modifiers: [.command, .shift])
                }
            } }
            .controlSize(.extraLarge).disabled(!busy.isEmpty)
            Text(status).font(.system(size: 13)).foregroundStyle(.secondary).frame(height: 16).contentTransition(.opacity)
                .animation(.easeOut(duration: 0.15), value: busy + said)
        }
        .onChange(of: file) { _, _ in said = "" }
    }
    private var status: String {
        if !busy.isEmpty { return busy }
        if !said.isEmpty { return said }
        if home.linking.contains(file) { return "Putting it online" }
        return home.link(for: file) ?? ""
    }

    @ViewBuilder private func big(_ text: String, _ icon: String, main: Bool = false, act: @escaping () -> Void) -> some View {
        let label = Label(text, systemImage: icon).font(.system(size: 16, weight: .semibold)).lineLimit(1).fixedSize()
        if main { Button(action: act) { label }.buttonStyle(.glassProminent) } else { Button(action: act) { label }.buttonStyle(.glass) }
    }

    /// What people get is the finished picture: the pointer, the camera and any edits, never the raw screen.
    private func ready(_ doing: String, _ then: @escaping (URL) async throws -> String) {
        busy = doing
        said = ""
        Task {
            do {
                StudioProjectRegistry.shared.flushDrafts()
                let url = home.film == nil && item.isVideo ? try await RecordingDeliverable.resolve(for: file) : file
                said = try await then(url)
            } catch { said = error.localizedDescription }
            busy = ""
        }
    }
    private func copy() {
        ready("Getting it ready") { url in
            NSPasteboard.general.clearContents()
            if !item.isVideo { try ScreenshotFileActions.copyImageToClipboard(from: url) } else {
                guard NSPasteboard.general.writeObjects([try Home.named(url, item.title) as NSURL]) else { throw CutError("The copy did not work. Try again.") }
            }
            return "Copied. Paste it into any chat."
        }
    }
    private func save() {
        ready("Saving") { url in
            let folder = FileManager.default.urls(for: .downloadsDirectory, in: .userDomainMask)[0]
            let stem = URL(fileURLWithPath: Home.fileName(url, item.title)).deletingPathExtension().lastPathComponent
            var to = folder.appendingPathComponent(Home.fileName(url, item.title))
            var n = 2
            while FileManager.default.fileExists(atPath: to.path) {
                to = folder.appendingPathComponent("\(stem) \(n).\(url.pathExtension)")
                n += 1
            }
            try FileManager.default.copyItem(at: url, to: to)
            return "It's in your Downloads."
        }
    }
    private func send() {
        ready("Getting it ready") { url in
            NSSharingServicePicker(items: [try Home.named(url, item.title)]).show(relativeTo: anchor.bounds, of: anchor, preferredEdge: .minY)
            return ""
        }
    }
    /// Links live on the person's own storage. Nothing leaves the Mac until they press this and have set that up.
    private func link() {
        ready("Making the link") { url in
            let link = try await home.makeLink(for: url, title: item.title)
            NSPasteboard.general.clearContents()
            NSPasteboard.general.setString(link, forType: .string)
            return "Link copied. Anyone who has it can watch."
        }
    }
    private struct Anchor: NSViewRepresentable {
        let view: NSView
        func makeNSView(context: Context) -> NSView { view }
        func updateNSView(_ view: NSView, context: Context) {}
    }
}

// MARK: - The screen

@MainActor @Observable
final class Screening {
    let player = AVPlayer()
    let face = AVPlayer()
    private(set) var time = 0.0
    private(set) var length = 0.0
    private(set) var playing = false
    private(set) var shape: CGFloat = 16 / 9
    private(set) var hasFace = false
    /// Where to begin the next file.
    @ObservationIgnored var start = 0.0
    @ObservationIgnored private var lead = 0.0
    @ObservationIgnored private var watch: Any?
    @ObservationIgnored private var turn = 0

    func load(_ url: URL, face camera: URL?, lead: Double, playing go: Bool) {
        turn += 1
        let mine = turn
        let begin = start
        start = 0
        self.lead = lead
        hasFace = camera != nil
        time = begin
        length = 0
        player.replaceCurrentItem(with: AVPlayerItem(url: url))
        face.replaceCurrentItem(with: camera.map { AVPlayerItem(url: $0) })
        face.isMuted = true
        if watch == nil {
            watch = player.addPeriodicTimeObserver(forInterval: CMTime(value: 1, timescale: 20), queue: .main) { [weak self] now in
                MainActor.assumeIsolated { self?.tick(now.seconds) }
            }
        }
        if begin > 0 { jump(to: begin) }
        go ? play() : pause()
        Task {
            let asset = AVURLAsset(url: url)
            let long = (try? await asset.load(.duration).seconds) ?? 0
            var size = CGSize(width: 16, height: 9)
            if let track = try? await asset.loadTracks(withMediaType: .video).first,
                let (natural, turn) = try? await track.load(.naturalSize, .preferredTransform)
            {
                size = natural.applying(turn)
            }
            guard mine == self.turn else { return }
            length = long
            shape = abs(size.width) / max(1, abs(size.height))
        }
    }
    private func tick(_ now: Double) {
        guard now.isFinite else { return }
        if playing || abs(now - time) > 0.3 { time = now }
        if length > 0, now >= length - 0.06, playing { pause() }
        if hasFace, playing, abs(face.currentTime().seconds - (now - lead)) > 0.15, now >= lead { follow(now) }
    }
    private func follow(_ now: Double) {
        face.seek(to: CMTime(seconds: max(0, now - lead), preferredTimescale: 600), toleranceBefore: .zero, toleranceAfter: .zero)
    }
    func play() {
        if length > 0, time >= length - 0.1 { jump(to: 0) }
        playing = true
        player.play()
        if hasFace { face.play() }
    }
    func pause() {
        playing = false
        player.pause()
        face.pause()
    }
    func toggle() { playing ? pause() : play() }
    func jump(to when: Double) {
        let when = max(0, length > 0 ? min(length, when) : when)
        time = when
        player.seek(to: CMTime(seconds: when, preferredTimescale: 600), toleranceBefore: .zero, toleranceAfter: .zero)
        if hasFace { follow(when) }
    }
    func close() {
        pause()
        if let watch { player.removeTimeObserver(watch) }
        watch = nil
        player.replaceCurrentItem(with: nil)
        face.replaceCurrentItem(with: nil)
    }
}

struct Theatre: View {
    let screening: Screening, chapters: [Chapter]
    @State private var over = false
    @State private var dragging = false

    var body: some View {
        GeometryReader { room in
            let fit = min(room.size.width, room.size.height * screening.shape)
            let size = CGSize(width: fit, height: fit / screening.shape)
            ZStack {
                Color.black
                Picture(player: screening.player)
                #if DEBUG
                    if Home.shared.posed != nil { Posed(player: screening.player) }
                #endif
                if screening.hasFace {
                    Picture(player: screening.face, fills: true).frame(width: size.width * 0.17, height: size.width * 0.17).clipShape(
                        .rect(cornerRadius: size.width * 0.035)
                    ).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing).padding(size.width * 0.022)
                }
                Color.clear.contentShape(.rect).onTapGesture { screening.toggle() }
                if !screening.playing {
                    Image(systemName: "play.fill").font(.system(size: 30)).foregroundStyle(.white).offset(x: 3).frame(width: 88, height: 88)
                        .glassEffect(.clear.tint(.black.opacity(0.4)).interactive(), in: .circle).allowsHitTesting(false).transition(.scale(scale: 0.85).combined(with: .opacity))
                }
                controls.padding(.horizontal, 18).padding(.vertical, 10).glassEffect(.clear.tint(.black.opacity(0.35)), in: .rect(cornerRadius: 22)).padding(14)
                    .frame(maxHeight: .infinity, alignment: .bottom)
                .opacity(over || dragging || !screening.playing ? 1 : 0)
            }
            .frame(width: size.width, height: size.height).clipShape(.rect(cornerRadius: 24)).shadow(color: .black.opacity(0.35), radius: 30, y: 12)
            .onHover { over = $0 }.animation(.easeOut(duration: 0.18), value: over).animation(
                .spring(response: 0.3, dampingFraction: 1), value: screening.playing
            )
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .accessibilityElement(children: .contain).accessibilityLabel("Player")
    }

    private var controls: some View {
        VStack(alignment: .leading, spacing: 7) {
            GeometryReader { bar in
                let width = bar.size.width
                HStack(spacing: 3) {
                    ForEach(Array(parts.enumerated()), id: \.offset) { _, part in
                        let share = (part.1 - part.0) / max(0.01, screening.length)
                        let done = min(1, max(0, (screening.time - part.0) / max(0.01, part.1 - part.0)))
                        Capsule().fill(.white.opacity(0.32)).overlay(alignment: .leading) {
                            GeometryReader { one in Capsule().fill(.white).frame(width: one.size.width * done) }
                        }
                        .clipShape(.capsule).frame(width: max(2, (width - 3 * Double(parts.count - 1)) * share))
                    }
                }
                .frame(height: over || dragging ? 7 : 5).frame(maxHeight: .infinity).contentShape(.rect)
                .gesture(
                    DragGesture(minimumDistance: 0).onChanged { move in
                        dragging = true
                        screening.jump(to: move.location.x / max(1, width) * screening.length)
                    }.onEnded { _ in dragging = false })
            }
            .frame(height: 18)
            .accessibilityElement().accessibilityLabel("Time").accessibilityValue(clock(screening.time)).accessibilityAdjustableAction { way in
                screening.jump(to: screening.time + (way == .increment ? 5 : -5))
            }
            HStack(spacing: 10) {
                Button { screening.toggle() } label: {
                    Image(systemName: screening.playing ? "pause.fill" : "play.fill").font(.system(size: 14)).frame(width: 20, height: 20).contentShape(
                        .rect)
                }.buttonStyle(.plain).accessibilityLabel(screening.playing ? "Pause" : "Play")
                Text("\(clock(screening.time)) / \(clock(screening.length))").font(.system(size: 13, weight: .medium)).monospacedDigit()
                if let now = chapters.last(where: { $0.at <= screening.time + 0.05 }) {
                    Text(now.title).font(.system(size: 13)).opacity(0.75).lineLimit(1)
                }
                Spacer()
            }
        }
        .foregroundStyle(.white)
    }
    /// One piece of the bar for each chapter.
    private var parts: [(Double, Double)] {
        let marks = chapters.map(\.at).filter { $0 > 0 && $0 < screening.length }
        return Array(zip([0] + marks, marks + [max(0.01, screening.length)]))
    }

    private struct Picture: NSViewRepresentable {
        let player: AVPlayer
        var fills = false
        func makeNSView(context: Context) -> FilmLayer {
            let view = FilmLayer()
            view.screen.videoGravity = fills ? .resizeAspectFill : .resizeAspect
            view.screen.player = player
            return view
        }
        func updateNSView(_ view: FilmLayer, context: Context) {}
    }
}

#if DEBUG
    /// A drawn picture of the window cannot hold video, so the docs get one still.
    private struct Posed: View {
        let player: AVPlayer
        @State private var still: CGImage?
        var body: some View {
            ZStack { if let still { Image(decorative: still, scale: 1).resizable().scaledToFit() } }
                .task(id: player.currentItem.map(ObjectIdentifier.init)) {
                    guard let asset = player.currentItem?.asset else { return }
                    still = try? await AVAssetImageGenerator(asset: asset).image(at: CMTime(seconds: 6, preferredTimescale: 600)).image
                }
        }
    }
#endif

// MARK: - A screenshot

struct PicturePage: View {
    let item: CaptureLibraryItem, home: Home
    @State private var picture: NSImage?
    @State private var small: CGImage?
    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            Color.clear.overlay {
                if let picture {
                    Image(nsImage: picture).resizable().scaledToFit().clipShape(.rect(cornerRadius: 12)).shadow(color: .black.opacity(0.35), radius: 30, y: 12)
                }
            }
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 3) {
                    NameField(item: item)
                    Text(item.ago).font(.system(size: 14)).foregroundStyle(.secondary)
                }
                Spacer(minLength: 20)
                ShareBar(item: item, home: home, file: item.fileURL)
            }
        }
        .padding([.horizontal, .bottom], 32).background { Backdrop(picture: small) }
        .task(id: item.thumbnailKey) {
            picture = NSImage(contentsOf: item.fileURL)
            small = await CaptureLibraryThumbnails.shared.image(for: item)
        }
    }
}

/// The room takes its light from the picture. It runs under the sidebar too, so the glass has something to bend.
struct Backdrop: View {
    let picture: CGImage?
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceTransparency) private var solid
    var body: some View {
        ZStack {
            if solid { Color(nsColor: .windowBackgroundColor) } else if let picture {
                Color.clear.overlay { Image(decorative: picture, scale: 1).resizable().scaledToFill().blur(radius: 90, opaque: true).saturation(1.3) }
                    .clipped().opacity(0.42)
                (scheme == .dark ? Color.black : .white).opacity(scheme == .dark ? 0.25 : 0.3)
            }
        }
        .animation(.easeOut(duration: 0.4), value: picture == nil).backgroundExtensionEffect().ignoresSafeArea()
    }
}
