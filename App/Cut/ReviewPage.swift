//  ReviewPage.swift
//  A finished film, one cut at a time. Scrub, click, say what you want, get the next version. A comment page, never a timeline: see docs/cuts.md.

import AVFoundation
import SwiftUI

struct ReviewPage: View {
    let item: CaptureLibraryItem, home: Home, film: URL
    @State private var screening = Screening()
    /// The version before, for the wipe.
    @State private var before = Screening()
    @State private var small: CGImage?
    @State private var viewing = 0
    @State private var ref = ""
    /// Stepping through what is new, instead of every cut.
    @State private var tour: Int?
    @State private var comparing = false
    @State private var wipe = 0.5
    @State private var writing = false
    @State private var text = ""
    @State private var marks: [[CGPoint]] = []
    @State private var shown: Review.Note?
    @State private var words: [RecordingTranscriptWord] = []
    @State private var whole = false
    @FocusState private var typing: Bool
    @Environment(\.accessibilityReduceMotion) private var still

    private var review: Review { home.review(film) ?? Review() }
    private var version: Review.Version? { review.version(viewing) ?? review.latest }
    private var cuts: [Review.Cut] { version?.cuts ?? [] }
    private var at: Int { cuts.firstIndex { $0.ref == ref } ?? 0 }
    private var cut: Review.Cut? { cuts.indices.contains(at) ? cuts[at] : nil }
    private var changes: [Review.Change] { version?.changes ?? [] }
    private var newest: Bool { version?.n == review.latest?.n }
    private var cutter: Cutter? { TinyWindow.shared.cutter.flatMap { Home.id($0.take.session) == item.id ? $0 : nil } }
    private var working: Bool { if let cutter, cutter.errand.film == film, case .working = cutter.stage { true } else { false } }
    private var locked: Bool { working || !newest }
    private var file: URL { newest ? film : Review.movie(viewing, of: film) }

    var body: some View {
        GeometryReader { room in
            let wide = room.size.width - 64
            ZStack {
                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        picture.frame(width: wide, height: max(230, min(wide / max(screening.shape, 1), room.size.height - 376))).padding(.top, 4)
                        scrubber.opacity(comparing ? 0 : 1).allowsHitTesting(!comparing).accessibilityHidden(comparing)
                        now.animation(still ? nil : .spring(response: 0.3, dampingFraction: 1), value: tour)
                        if writing { composer } else { keys }
                        VStack(alignment: .leading, spacing: 34) {
                            if !review.questions.filter({ $0.version == version?.n }).isEmpty { asks }
                            if !review.notes.isEmpty { notes }
                            all
                            sharing
                        }
                        .padding(.top, 20)
                    }
                    .padding(.horizontal, 32).padding(.bottom, 60)
                }
                if home.making, let cutter { MakePage(cutter: cutter, item: item, close: { home.making = false }).transition(.opacity) }
            }
            .frame(width: room.size.width, height: room.size.height)
        }
        .background { Backdrop(picture: small) }
        .animation(.easeOut(duration: 0.2), value: home.making)
        .onChange(of: review.latest?.n, initial: true) { _, now in if let now { show(now, first: true) } }
        .onChange(of: home.making) { _, now in if now { stop() } }
        #if DEBUG
            .onChange(of: home.act) { _, act in pose(act) }
        #endif
        .onDisappear {
            screening.close()
            before.close()
        }
        .focusable().focusEffectDisabled()
        .onKeyPress(.space) { key { toggle() } }
        .onKeyPress(.leftArrow) { key { step(-1) } }
        .onKeyPress(.rightArrow) { key { step(1) } }
        .task { small = await CaptureLibraryThumbnails.shared.image(for: item) }
    }
    private func key(_ act: () -> Void) -> KeyPress.Result {
        guard !typing, !home.making else { return .ignored }
        act()
        return .handled
    }

    #if DEBUG
        private func pose(_ act: String) {
            let words = act.split(separator: " ").map(String.init)
            guard let what = words.first, let latest = review.latest else { return }
            show(latest.n, first: what == "new" || what == "compare")
            if what == "cut" || what == "write" { play(words.last!) }
            if what == "compare" { comparing = true; play(ref) }
            if what == "write" {
                write()
                text = "Hold this longer, so I can read it"
                marks = [(0...40).map { let a = Double($0) / 40 * 6.4; return CGPoint(x: 0.36 + 0.17 * cos(a), y: 0.42 + 0.2 * sin(a)) }]
            }
            screening.jump(to: screening.time + min(1.6, (cut?.length ?? 0) * 0.6))
            before.jump(to: before.time + 1)
        }
    #endif

    // MARK: Going through it

    private func show(_ n: Int, first: Bool = false) {
        viewing = n
        whole = false
        stopWriting()
        words = Review.words(n, of: film)
        screening.load(Review.movie(n, of: film), face: nil, lead: 0, playing: false)
        tour = first && changes.contains { $0.ref != nil } ? 0 : nil
        comparing = false
        if let from = version?.from { before.load(Review.movie(from, of: film), face: nil, lead: 0, playing: false) }
        if let tour, let change = changes[tour].ref { play(change) } else if let first = cuts.first { play(first.ref) }
    }
    private func play(_ next: String) {
        guard let one = version?.cut(next) else { return }
        ref = next
        shown = nil
        // Pictures of the window are drawn with nobody watching, so nothing starts by itself there.
        screening.play(from: one.at, to: one.end, go: home.posed == nil)
        if comparing { follow() }
    }
    /// The same cut in the version before, from its own beginning.
    private func follow() {
        guard let from = review.version(version?.from), let old = from.cut(ref) else { return before.pause() }
        before.player.isMuted = true
        let into = min(old.length - 0.05, max(0, screening.time - (cut?.at ?? 0)))
        before.play(from: old.at + into, to: old.end, go: screening.playing)
    }
    private func step(_ way: Int) {
        whole = false
        stopWriting()
        if let now = tour {
            let next = now + way
            if changes.indices.contains(next) {
                tour = next
                if let change = changes[next].ref { play(change) } else { stop() }
            } else if way > 0 { endTour() }
        } else if cuts.indices.contains(at + way) { play(cuts[at + way].ref) } else if way < 0, let first = cuts.first { play(first.ref) }
    }
    private func endTour() {
        tour = nil
        comparing = false
        before.pause()
        if let first = cuts.first { play(first.ref) }
    }
    private func toggle() {
        if screening.playing { stop() } else if whole { screening.play() } else if let cut {
            // Near the end means they want to see it again.
            if screening.time >= cut.end - 0.12 || screening.time < cut.at - 0.05 { play(cut.ref) } else {
                screening.play(from: screening.time, to: cut.end, go: true)
                if comparing { follow() }
            }
        }
    }
    private func stop() {
        screening.pause()
        before.pause()
    }
    private func playAll() {
        tour = nil
        comparing = false
        whole = true
        stopWriting()
        shown = nil
        screening.play(from: 0, to: nil, go: true)
    }

    // MARK: Scrubbing and commenting

    /// Move over it to look, click it to comment on that very moment.
    private var scrubber: some View {
        HStack(spacing: 14) {
            ScrubLine(
                time: screening.time, length: version?.length ?? 0,
                dots: review.notes.filter { $0.version == version?.n }.map { .init(id: $0.id, at: $0.at, open: $0.answered == nil) },
                skims: !screening.playing && !writing && shown == nil, move: scrub, stop: { time in
                    scrub(time)
                    if !locked { write() }
                }, open: { id in if let note = review.notes.first(where: { $0.id == id }) { go(note) } })
            Text("\(clock(screening.time)) of \(clock(version?.length ?? 0))").font(.system(size: 14, weight: .medium)).monospacedDigit().foregroundStyle(.secondary)
        }
        .help(locked ? "Move along to look around" : "Move along to look around. Click to comment on that moment")
    }
    private func scrub(_ time: Double) {
        if screening.playing { stop() }
        whole = false
        tour = nil
        shown = nil
        // Lines drawn on one frame mean nothing on the next.
        if writing, abs(time - screening.time) > 0.04 { marks = [] }
        screening.skim(to: time)
        if let here = version?.cut(at: time), here.ref != ref { ref = here.ref }
    }

    // MARK: The picture

    private var picture: some View {
        GeometryReader { room in
            let fit = min(room.size.width, room.size.height * screening.shape)
            let size = CGSize(width: fit, height: fit / screening.shape)
            ZStack {
                Color.black
                Theatre.Picture(player: screening.player)
                #if DEBUG
                    if home.posed != nil, ProcessInfo.processInfo.environment["PACE"] == nil { Theatre.Posed(player: screening.player, time: screening.time) }
                #endif
                if comparing { older(size) }
                Drawing(marks: writing ? marks : shown?.marks ?? [])
                Color.clear.contentShape(.rect).gesture(draw(size))
                if comparing { handle(size) }
                if !screening.playing, !writing, shown == nil, !comparing {
                    Image(systemName: screening.time >= (cut?.end ?? 0) - 0.12 && !whole ? "arrow.counterclockwise" : "play.fill").font(.system(size: 28, weight: .semibold)).foregroundStyle(.white).frame(width: 84, height: 84)
                        .smoked(.circle).allowsHitTesting(false).transition(.scale(scale: 0.85).combined(with: .opacity))
                }
            }
            .frame(width: size.width, height: size.height).clipShape(.rect(cornerRadius: 24)).shadow(color: .black.opacity(0.35), radius: 30, y: 12)
            .animation(.spring(response: 0.3, dampingFraction: 1), value: screening.playing)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .onChange(of: screening.time) { _, time in if whole, let here = version?.cut(at: time), here.ref != ref { ref = here.ref } }
        .accessibilityElement(children: .contain).accessibilityLabel("Player")
        .accessibilityAction(named: "Play or pause") { toggle() }
    }
    /// A click plays or stops. A drag circles something, and that is how a note starts.
    private func draw(_ size: CGSize) -> some Gesture {
        DragGesture(minimumDistance: 0).onChanged { move in
            guard !locked, !comparing, writing || hypot(move.translation.width, move.translation.height) > 6 else { return }
            if !writing { write() }
            let point = CGPoint(x: min(1, max(0, move.location.x / size.width)), y: min(1, max(0, move.location.y / size.height)))
            if stroke { marks[marks.count - 1].append(point) } else {
                stroke = true
                marks.append([CGPoint(x: move.startLocation.x / size.width, y: move.startLocation.y / size.height), point])
            }
        }.onEnded { move in
            if stroke {
                stroke = false
                // A click while writing leaves a dot nobody meant.
                if hypot(move.translation.width, move.translation.height) < 4, marks.last?.count ?? 0 < 4 { marks.removeLast() }
            } else if hypot(move.translation.width, move.translation.height) <= 6 { toggle() }
        }
    }
    @State private var stroke = false

    private func older(_ size: CGSize) -> some View {
        ZStack {
            Color.black
            if review.version(version?.from)?.cut(ref) != nil {
                Theatre.Picture(player: before.player)
                #if DEBUG
                    if home.posed != nil, ProcessInfo.processInfo.environment["PACE"] == nil { Theatre.Posed(player: before.player, time: before.time) }
                #endif
            } else { Text("This cut is new").font(.system(size: 17, weight: .medium)).foregroundStyle(.white.opacity(0.7)).frame(width: size.width * wipe) .frame(maxWidth: .infinity, alignment: .leading) }
        }
        .mask(alignment: .leading) { Rectangle().frame(width: size.width * wipe) }.allowsHitTesting(false)
    }
    private func handle(_ size: CGSize) -> some View {
        ZStack {
            HStack {
                tag("Version \(version?.from ?? 1)").opacity(wipe > 0.14 ? 1 : 0)
                Spacer()
                tag("Version \(version?.n ?? 2)").opacity(wipe < 0.86 ? 1 : 0)
            }.padding(16).frame(maxHeight: .infinity, alignment: .top)
            Rectangle().fill(.white).frame(width: 2).shadow(radius: 3).overlay {
                Image(systemName: "chevron.left.chevron.right").font(.system(size: 14, weight: .bold)).foregroundStyle(.white).frame(width: 44, height: 44)
                    .smoked(.circle)
            }
            .contentShape(.rect.inset(by: -22)).position(x: size.width * wipe, y: size.height / 2)
            .gesture(DragGesture(minimumDistance: 0, coordinateSpace: .named("picture")).onChanged { wipe = min(0.98, max(0.02, $0.location.x / size.width)) })
            .accessibilityElement().accessibilityLabel("Compare the two versions").accessibilityValue("\(Int(wipe * 100)) percent").accessibilityAdjustableAction { way in
                wipe = min(0.98, max(0.02, wipe + (way == .increment ? 0.1 : -0.1)))
            }
        }
        .coordinateSpace(.named("picture"))
    }
    private func tag(_ text: String) -> some View {
        Text(text).font(.system(size: 13, weight: .semibold)).foregroundStyle(.white).padding(.horizontal, 12).frame(height: 30).smoked(.capsule)
    }

    // MARK: This cut

    private var now: some View {
        HStack(alignment: .center, spacing: 16) {
            arrow("Go back", "chevron.left", tour.map { $0 == 0 } ?? (at == 0)) { step(-1) }
            VStack(alignment: .leading, spacing: 4) {
                Text(place).font(.system(size: 14, weight: .medium)).foregroundStyle(.secondary).monospacedDigit().contentTransition(.numericText())
                Text(line).font(.system(size: 24, weight: .bold)).tracking(-0.5).lineLimit(3).minimumScaleFactor(0.7).strikethrough(cut.map { newest && review.isOut($0.ref) } ?? false)
                    .foregroundStyle(cut.map { newest && review.isOut($0.ref) } ?? false ? .secondary : .primary).textSelection(.enabled)
            }
            .frame(maxWidth: .infinity, minHeight: 80, alignment: .leading)
            arrow("Next", "chevron.right", tour == nil && at >= cuts.count - 1) { step(1) }
        }
    }
    private var place: String {
        if let tour { return "What's new, \(tour + 1) of \(changes.count)" }
        guard let cut else { return "" }
        var out = "Cut \(at + 1) of \(cuts.count)"
        guard newest else { return out + ", version \(viewing)" }
        if review.isOut(cut.ref) { return out + ", going" }
        if review.held(cut.ref) > 0 { out += ", held \(Review.seconds(review.held(cut.ref))) longer" }
        if review.isTighter(cut.ref) { out += ", tighter" }
        return out
    }
    private var line: String {
        if let tour, changes.indices.contains(tour) { return changes[tour].text }
        guard let cut else { return "" }
        return cut.text.isEmpty ? "Nobody talks here" : cut.text
    }
    private func arrow(_ name: String, _ icon: String, _ off: Bool, act: @escaping () -> Void) -> some View {
        Button(action: act) { Image(systemName: icon).font(.system(size: 19, weight: .bold)).frame(width: 34, height: 40) }.buttonStyle(.glass).buttonBorderShape(.circle).controlSize(.extraLarge)
            .disabled(off).accessibilityLabel(name).help(name)
    }

    @ViewBuilder private var keys: some View {
        if tour != nil {
            HStack(spacing: 8) {
                if version?.from != nil, changes[tour ?? 0].ref != nil {
                    key(comparing ? "Stop comparing" : "Compare", "rectangle.split.2x1", on: comparing) {
                        comparing.toggle()
                        wipe = 0.5
                        if comparing { play(ref) } else { before.pause() }
                    }
                }
                if !locked { key("Comment", "bubble.left") { write() } }
                Spacer()
                Button("See every cut", systemImage: "checkmark") { endTour() }.buttonStyle(GlassKey(main: true, tall: true))
            }
        } else if let cut {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 8) {
                    if !locked { edits(cut) }
                    Spacer(minLength: 12)
                    main
                }
                VStack(alignment: .leading, spacing: 10) {
                    if !locked { HStack(spacing: 8) { edits(cut) } }
                    HStack {
                        Spacer()
                        main
                    }
                }
            }
        }
    }
    @ViewBuilder private func edits(_ cut: Review.Cut) -> some View {
        let out = review.isOut(cut.ref)
        key(out ? "Keep it" : "Cut it out", out ? "arrow.uturn.backward" : "scissors", on: out) {
            change { $0.toggle(.drop(cut.ref)) }
        }.disabled(!out && review.moves.filter { if case .drop = $0 { true } else { false } }.count >= cuts.count - 1)
        if !out {
            key("Hold longer", "plus") { change { $0.hold(cut.ref, 1) } }.disabled(review.held(cut.ref) >= 5)
            if review.held(cut.ref) > 0 { key("Less", "minus") { change { $0.hold(cut.ref, -1) } } }
            if Review.slack(cut.say, words) > 0.25 {
                key("Tighten", "arrow.right.and.line.vertical.and.arrow.left", on: review.isTighter(cut.ref)) { change { $0.toggle(.tighter(cut.ref)) } }
            }
            key("Comment", "bubble.left") { write() }
        }
    }
    @ViewBuilder private var main: some View {
        if working {
            Button { home.making = true } label: {
                HStack(spacing: 8) {
                    ReelSpin(size: 20)
                    Text("Gibbon is on it")
                }
            }.buttonStyle(GlassKey(tall: true))
        } else if newest, review.waiting > 0 {
            Button(review.waiting == 1 ? "Make 1 change" : "Make \(review.waiting) changes", systemImage: "wand.and.stars") { make() }
                .buttonStyle(GlassKey(main: true, tall: true)).disabled(TinyWindow.shared.isBusy)
                .help(review.open.isEmpty ? "Done on this Mac" : "Sends your comments and the frames you marked to \(Engine.preferred.name)")
        } else if review.approved == viewing {
            if let folder = cutter?.delivered { Button("Show the files", systemImage: "folder") { NSWorkspace.shared.activateFileViewerSelecting([folder]) }.buttonStyle(GlassKey(tall: true)) }
            Label("Approved", systemImage: "checkmark.seal.fill").font(.system(size: 15, weight: .semibold)).foregroundStyle(.tint).padding(.horizontal, 8).frame(height: 36)
        } else {
            Button(newest ? "Approve it" : "Approve version \(viewing)", systemImage: "checkmark.seal") { approve() }.buttonStyle(GlassKey(main: true, tall: true))
                .disabled(TinyWindow.shared.isBusy).help("Saves a 4K film, a light copy, captions and three pictures to your Downloads")
        }
    }
    private func key(_ name: String, _ icon: String, on: Bool = false, act: @escaping () -> Void) -> some View {
        Button(name, systemImage: icon, action: act).buttonStyle(GlassKey(tall: true)).tint(on ? .accentColor : nil).accessibilityAddTraits(on ? .isSelected : [])
    }
    private func change(_ edit: (inout Review) -> Void) { home.change(film, edit) }
    private func make() {
        stop()
        if let session = item.session { TinyWindow.shared.run(.revise(film), session) }
    }
    private func approve() {
        stop()
        let downloads = FileManager.default.urls(for: .downloadsDirectory, in: .userDomainMask)[0]
        if let session = item.session { TinyWindow.shared.run(.deliver(film, version: viewing, to: downloads, title: item.title), session) }
    }

    // MARK: Saying something

    private func write() {
        stop()
        whole = false
        if let here = version?.cut(at: screening.time) { ref = here.ref }
        shown = nil
        writing = true
        typing = true
    }
    private func stopWriting() {
        writing = false
        typing = false
        text = ""
        marks = []
    }
    private var composer: some View {
        HStack(alignment: .center, spacing: 8) {
            Text(clock(screening.time)).monospacedDigit().font(.system(size: 14, weight: .semibold)).padding(.horizontal, 12).frame(height: 36).background(Sloosh.quiet, in: .capsule)
                .help("Your comment stays on this moment")
            TextField(marks.isEmpty ? "What should change at this moment? Drag on the picture to circle it" : "What about it?", text: $text).textFieldStyle(.plain).font(.system(size: 17)).focused($typing)
                .onSubmit(add).onExitCommand { stopWriting() }.padding(.horizontal, 16).frame(height: 44).background(Sloosh.quiet, in: .capsule)
            if !marks.isEmpty { Button("Undo the drawing", systemImage: "arrow.uturn.backward") { marks.removeLast() }.labelStyle(.iconOnly).buttonStyle(GlassKey(tall: true)).help("Undo the last line") }
            Button("Never mind", systemImage: "xmark") { stopWriting() }.buttonStyle(GlassKey(tall: true))
            Button("Add comment", systemImage: "plus") { add() }.buttonStyle(GlassKey(main: true, tall: true)).disabled(empty)
        }
    }
    private var empty: Bool { text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && marks.isEmpty }
    private func add() {
        guard !empty, let version else { return }
        let note = Review.Note(version: version.n, ref: ref, at: screening.time, text: text.trimmingCharacters(in: .whitespacesAndNewlines), marks: marks)
        change { $0.notes.append(note) }
        stopWriting()
        shown = note
    }

    // MARK: Under the picture

    private func heading(_ text: String) -> some View { Text(text).font(.system(size: 22, weight: .bold)).tracking(-0.4) }

    private var notes: some View {
        VStack(alignment: .leading, spacing: 10) {
            heading("Comments")
            ForEach(review.notes.sorted { ($0.answered == nil ? 0 : 1, -$0.version, $0.at) < ($1.answered == nil ? 0 : 1, -$1.version, $1.at) }) { note in
                NoteCard(note: note, here: shown?.id == note.id, locked: working, open: { go(note) }, say: { words in
                    change { review in
                        guard let i = review.notes.firstIndex(where: { $0.id == note.id }) else { return }
                        review.notes[i].replies.append(.init(text: words))
                        review.notes[i].answered = nil
                    }
                }, drop: { change { $0.notes.removeAll { $0.id == note.id } } })
            }
            if !review.open.isEmpty {
                Text("Comments go to \(Engine.preferred.name) with your words and the frames you marked. The video stays on this Mac.").font(.system(size: 13)).foregroundStyle(.secondary)
            }
        }
    }
    /// Back to the frame it was written on, in the version it was written about.
    private func go(_ note: Review.Note) {
        if viewing != note.version { show(note.version) }
        tour = nil
        comparing = false
        whole = false
        stopWriting()
        stop()
        ref = note.ref
        screening.jump(to: note.at)
        shown = note
    }

    private var asks: some View {
        VStack(alignment: .leading, spacing: 14) {
            ForEach(review.questions.filter { $0.version == version?.n }) { question in
                VStack(alignment: .leading, spacing: 12) {
                    Button { play(question.ref) } label: { heading(question.ask) }.buttonStyle(.plain).help("See the cut")
                    if !question.lean.isEmpty { Text(question.lean).font(.system(size: 15)).foregroundStyle(.secondary) }
                    HStack(alignment: .top, spacing: 14) {
                        ForEach(question.options.indices, id: \.self) { n in
                            let picked = (review.picked(question) ?? question.used) == n
                            Button { change { $0.pick(question, n) } } label: {
                                VStack(alignment: .leading, spacing: 8) {
                                    Color.black.aspectRatio(max(0.8, screening.shape), contentMode: .fit).overlay {
                                        if let image = NSImage(contentsOf: Review.still(question, n, of: film)) { Image(nsImage: image).resizable().scaledToFit() }
                                    }
                                    .clipShape(.rect(cornerRadius: 14)).overlay { RoundedRectangle(cornerRadius: 14).strokeBorder(Color.accentColor, lineWidth: picked ? 3 : 0) }
                                    Label(question.options[n].name + (n == question.used ? ", in this cut" : ""), systemImage: picked ? "checkmark.circle.fill" : "circle").font(.system(size: 15, weight: .semibold))
                                        .foregroundStyle(picked ? AnyShapeStyle(.tint) : AnyShapeStyle(.primary))
                                }
                                .contentShape(.rect)
                            }
                            .buttonStyle(.plain).frame(maxWidth: 280).disabled(locked).accessibilityAddTraits(picked ? .isSelected : [])
                        }
                    }
                }
                .padding(20).frame(maxWidth: .infinity, alignment: .leading).background(Sloosh.card, in: .rect(cornerRadius: 22))
            }
        }
    }

    private var all: some View {
        let gone = Review.gone(cuts, words)
        return VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: 8) {
                heading("Every cut")
                Spacer()
                Button("Play it all", systemImage: "play.fill") { playAll() }.buttonStyle(GlassKey())
                if review.versions.count > 1 {
                    Pill(title: "Version \(viewing)", icon: "square.stack") {
                        ForEach(review.versions.reversed()) { one in
                            Button("Version \(one.n)" + (one.n == review.latest?.n ? ", the latest" : "") + (one.n == review.approved ? ", approved" : "")) { show(one.n) }
                        }
                    }
                }
            }
            .padding(.bottom, 8)
            ForEach(gone.filter { $0.after == nil }) { out($0) }
            ForEach(Array(cuts.enumerated()), id: \.element.id) { i, cut in
                CutRow(n: i + 1, cut: cut, here: cut.ref == ref, out: newest && review.isOut(cut.ref), notes: review.open.filter { $0.ref == cut.ref }.count) {
                    tour = nil
                    whole = false
                    stopWriting()
                    play(cut.ref)
                }
                ForEach(gone.filter { $0.after == cut.ref }) { out($0) }
            }
        }
    }
    private func out(_ gone: Review.Gone) -> some View {
        let back = newest && review.isBack(gone)
        return HStack(spacing: 14) {
            Image(systemName: back ? "arrow.uturn.backward" : "scissors").font(.system(size: 11)).foregroundStyle(.tertiary).frame(width: 26)
            Text(gone.text).font(.system(size: 14)).strikethrough(!back).foregroundStyle(back ? AnyShapeStyle(.primary) : AnyShapeStyle(.tertiary)).lineLimit(2)
            if !locked { Button(back ? "Leave it out" : "Bring back") { change { $0.toggle(.back(gone.first, gone.last)) } }.buttonStyle(.plain).font(.system(size: 13, weight: .semibold)).foregroundStyle(.tint) }
            Spacer(minLength: 0)
        }
        .padding(.vertical, 5)
    }

    private var sharing: some View {
        ViewThatFits(in: .horizontal) {
            HStack(alignment: .top, spacing: 20) {
                title
                Spacer(minLength: 20)
                ShareBar(item: item, home: home, file: file)
            }
            VStack(alignment: .leading, spacing: 14) {
                title
                ShareBar(item: item, home: home, file: file)
            }
        }
    }
    private var title: some View {
        VStack(alignment: .leading, spacing: 3) {
            NameField(item: item).frame(minWidth: 180, alignment: .leading)
            if let cutter, case .done(let made) = cutter.stage, made == film, !cutter.note.isEmpty { Text(cutter.note).font(.system(size: 14)).foregroundStyle(.secondary) } else {
                Text(item.ago).font(.system(size: 14)).foregroundStyle(.secondary)
            }
        }
    }
}

private struct CutRow: View {
    let n: Int, cut: Review.Cut, here: Bool, out: Bool, notes: Int
    let act: () -> Void
    @State private var over = false
    var body: some View {
        Button(action: act) {
            HStack(alignment: .firstTextBaseline, spacing: 14) {
                Text("\(n)").monospacedDigit().foregroundStyle(here ? AnyShapeStyle(.tint) : AnyShapeStyle(.secondary)).frame(width: 26, alignment: .center)
                Text(cut.text.isEmpty ? "Nobody talks here" : cut.text).strikethrough(out).foregroundStyle(out ? .secondary : .primary).multilineTextAlignment(.leading).lineSpacing(3)
                    .frame(maxWidth: 720, alignment: .leading)
                if notes > 0 { Label("\(notes)", systemImage: "bubble.left.fill").font(.system(size: 13, weight: .semibold)).foregroundStyle(.tint).accessibilityLabel(notes == 1 ? "1 comment" : "\(notes) comments") }
                Spacer(minLength: 0)
            }
            .font(.system(size: 16, weight: .medium)).padding(.vertical, 9).padding(.trailing, 12).background(.primary.opacity(here ? 0.12 : over ? 0.06 : 0), in: .rect(cornerRadius: 10))
            .contentShape(.rect)
        }
        .buttonStyle(.plain).onHover { over = $0 }
    }
}

private struct NoteCard: View {
    let note: Review.Note, here: Bool, locked: Bool
    let open: () -> Void, say: (String) -> Void, drop: () -> Void
    @State private var more = ""
    @State private var replying = false
    @FocusState private var typing: Bool
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Button(action: open) {
                HStack(alignment: .firstTextBaseline, spacing: 12) {
                    Image(systemName: note.answered == nil ? "circle" : "checkmark.circle.fill").foregroundStyle(note.answered == nil ? AnyShapeStyle(.secondary) : AnyShapeStyle(.tint))
                    Text(note.text.isEmpty ? "Look at this" : note.text).font(.system(size: 16, weight: .semibold)).multilineTextAlignment(.leading)
                    if !note.marks.isEmpty { Image(systemName: "scribble").foregroundStyle(.secondary).accessibilityLabel("With a drawing") }
                    Spacer(minLength: 12)
                    Text("Version \(note.version), \(clock(note.at))").font(.system(size: 13)).monospacedDigit().foregroundStyle(.secondary)
                }.contentShape(.rect)
            }.buttonStyle(.plain).help("Show the frame")
            ForEach(note.replies.indices, id: \.self) { i in
                let reply = note.replies[i]
                (Text(reply.by.isEmpty ? "You  " : reply.by + "  ").fontWeight(.semibold) + Text(reply.text).foregroundStyle(.secondary)).font(.system(size: 15)).padding(.leading, 28)
            }
            if !locked {
                HStack(spacing: 14) {
                    if replying {
                        TextField("Say more", text: $more).textFieldStyle(.plain).font(.system(size: 15)).focused($typing).padding(.horizontal, 12).frame(height: 32).background(Sloosh.quiet, in: .capsule)
                            .onSubmit(send).onExitCommand { replying = false }
                    } else {
                        Button("Reply", systemImage: "arrowshape.turn.up.left") {
                            replying = true
                            typing = true
                        }
                        if note.answered == nil { Button("Take it back", systemImage: "xmark", action: drop) }
                    }
                }
                .buttonStyle(.plain).font(.system(size: 13, weight: .medium)).foregroundStyle(.secondary).padding(.leading, 28)
            }
        }
        .padding(16).frame(maxWidth: .infinity, alignment: .leading).background(.primary.opacity(here ? 0.12 : 0.06), in: .rect(cornerRadius: 18))
    }
    private func send() {
        let words = more.trimmingCharacters(in: .whitespacesAndNewlines)
        if !words.isEmpty { say(words) }
        more = ""
        replying = false
    }
}

/// Lines drawn on the picture.
private struct Drawing: View {
    let marks: [[CGPoint]]
    var body: some View {
        Canvas { context, size in
            for mark in marks where mark.count > 1 {
                var path = Path()
                path.addLines(mark.map { CGPoint(x: $0.x * size.width, y: $0.y * size.height) })
                context.stroke(path, with: .color(.white), style: StrokeStyle(lineWidth: 8, lineCap: .round, lineJoin: .round))
                context.stroke(path, with: .color(.red), style: StrokeStyle(lineWidth: 4.5, lineCap: .round, lineJoin: .round))
            }
        }
        .allowsHitTesting(false)
    }
}

extension View {
    /// Dark glass over the picture. Drawn pictures of the page can't hold glass over video, so they get plain smoke.
    @ViewBuilder fileprivate func smoked(_ shape: some Shape) -> some View {
        if Home.shared.posed != nil { background(.black.opacity(0.5), in: shape) } else { glassEffect(.clear.tint(.black.opacity(0.4)).interactive(), in: shape) }
    }
}
