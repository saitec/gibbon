//  MakePage.swift
//  Opens the moment a recording ends. The take plays at the top, three things to make lie under it. Then templates, then the wait.

import SwiftUI

struct MakePage: View {
    @Bindable var cutter: Cutter
    let item: CaptureLibraryItem
    let close: () -> Void
    @Environment(\.accessibilityReduceMotion) private var still
    @Environment(\.colorScheme) private var scheme

    private enum Step: Equatable { case choose, templates, wait, ask }
    private var step: Step {
        switch cutter.stage {
        case .choosing, .done: cutter.picked ? .templates : .choose
        case .working: .wait
        default: .ask
        }
    }
    var body: some View {
        ZStack {
            SeeThrough().overlay((scheme == .dark ? Color.black : .white).opacity(0.45)).ignoresSafeArea().contentShape(.rect).onTapGesture {}
            switch step {
            case .choose: ChooseStep(cutter: cutter, item: item, close: close).transition(move(-1))
            case .templates: TemplateStep(cutter: cutter, close: close).transition(move(1))
            case .wait: WaitStep(cutter: cutter, close: close).transition(.opacity)
            case .ask: AskStep(cutter: cutter, close: close).transition(.opacity)
            }
        }
        .foregroundStyle(Sloosh.words).animation(still ? .easeOut(duration: 0.15) : .spring(response: 0.36, dampingFraction: 1), value: step)
        // A second in, so it never fights with the page sliding open.
        .task { try? await Task.sleep(for: .seconds(1)); if !Task.isCancelled, step != .wait { WaitPage.getReady() } }
        .onDisappear { WaitPage.putAway() }
    }
    /// Forward goes right and back comes from the left, so it is clear where the last step went.
    private func move(_ side: CGFloat) -> AnyTransition { still ? .opacity : .offset(x: side * 40).combined(with: .opacity) }
}

private struct Shut: View {
    let act: () -> Void
    var body: some View {
        Button(action: act) { Image(systemName: "xmark").font(.system(size: 14, weight: .bold)).frame(width: 20, height: 20) }.buttonStyle(.glass)
            .buttonBorderShape(.circle).controlSize(.large).accessibilityLabel("Close").keyboardShortcut(.cancelAction)
    }
}

// MARK: - One: what should it become

private struct ChooseStep: View {
    @Bindable var cutter: Cutter
    let item: CaptureLibraryItem
    let close: () -> Void
    @State private var screening = Screening()

    var body: some View {
        GeometryReader { room in
            let cards = min(max(210, room.size.height * 0.36), 300)
            VStack(spacing: 18) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Nice take. What should it become?").font(.system(size: 30, weight: .bold)).tracking(-0.8)
                        if !item.length.isEmpty { Text(item.length).font(.system(size: 15)).foregroundStyle(.secondary) }
                    }
                    Spacer()
                    Shut(act: close)
                }
                Theatre(screening: screening, chapters: []).frame(maxHeight: .infinity)
                HStack(spacing: 14) { ForEach(EditKind.allCases) { kind in KindCard(kind: kind) { cutter.pick(kind) } } }.frame(height: cards)
                Button("Keep it as it is", systemImage: "square.and.arrow.up") { close() }.buttonStyle(GlassKey(tall: true))
                    .help("Skip the edit. Watch it, share it, come back to this later.")
            }
            .padding(.horizontal, 32).padding(.top, 8).padding(.bottom, 22).frame(width: room.size.width, height: room.size.height)
        }
        .task(id: cutter.take.movie) {
            let camera = cutter.take.isCamera ? nil : cutter.take
            screening.load(cutter.take.movie, face: camera?.camera, lead: camera?.cameraLead ?? 0, playing: false)
        }
        .onDisappear { screening.close() }
    }
}

/// The same few seconds, edited three ways, big enough to choose by eye.
private struct KindCard: View {
    let kind: EditKind, pick: () -> Void
    @State private var over = false
    @State private var slim = false
    var body: some View {
        Button(action: pick) {
            Color.clear.overlay { Thumb(source: Thumb.shipped("edits", kind.rawValue), playing: over) }
                .overlay(alignment: .bottom) {
                    HStack(alignment: .top, spacing: 11) {
                        if !slim { Image(systemName: kind.icon).font(.system(size: 17, weight: .semibold)).frame(width: 24, height: 24) }
                        VStack(alignment: .leading, spacing: 2) {
                            Text(kind.name).font(.system(size: 18, weight: .bold)).tracking(-0.3)
                            Text(kind.line).font(.system(size: 13)).opacity(0.82).lineLimit(slim ? 3 : 2, reservesSpace: true).multilineTextAlignment(.leading)
                        }
                        Spacer(minLength: 0)
                    }
                    .foregroundStyle(.white).padding(14).background { Rectangle().fill(.black.opacity(0.35)).background(.ultraThinMaterial).environment(\.colorScheme, .dark) }
                }
                .clipShape(.rect(cornerRadius: 22))
                .overlay { RoundedRectangle(cornerRadius: 22).strokeBorder(.white.opacity(over ? 0.55 : 0.16), lineWidth: over ? 2 : 1) }.contentShape(.rect)
        }
        .onGeometryChange(for: Bool.self) { $0.size.width < 230 } action: { slim = $0 }
        .buttonStyle(Press()).onHover { over = $0 }.accessibilityLabel("\(kind.name). \(kind.line)")
    }
}

private struct Press: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var still
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.scaleEffect(configuration.isPressed && !still ? 0.975 : 1).animation(.easeOut(duration: 0.1), value: configuration.isPressed)
    }
}

// MARK: - Two: which style

private struct TemplateStep: View {
    @Bindable var cutter: Cutter
    let close: () -> Void
    @State private var skills = SkillStore.all()
    @State private var opening = false
    @State private var over = false
    @State private var busy = false
    @State private var find = ""
    @State private var naming = false
    @State private var adding = false
    @State private var trouble = ""
    @State private var command = Engine.command
    @State private var shelf = Shelf.looks
    @FocusState private var finding: Bool
    @State private var cloud = CloudUploader.shared
    private var engine: Engine { cutter.engine }

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 14) {
                Button { cutter.picked = false } label: { Image(systemName: "chevron.left").font(.system(size: 14, weight: .bold)).frame(width: 20, height: 20) }
                    .buttonStyle(.glass).buttonBorderShape(.circle).controlSize(.large).accessibilityLabel("Back")
                VStack(alignment: .leading, spacing: 2) {
                    Text(cutter.kind.name).font(.system(size: 30, weight: .bold)).tracking(-0.8)
                    Text(trouble.isEmpty ? help : trouble).font(.system(size: 15)).foregroundStyle(.secondary).lineLimit(2)
                }
                Spacer()
                HStack(spacing: 7) {
                    Image(systemName: "magnifyingglass").font(.system(size: 13, weight: .semibold)).foregroundStyle(.secondary)
                    TextField("Find a style", text: $find).textFieldStyle(.plain).font(.system(size: 14)).focused($finding)
                    if !find.isEmpty {
                        Button { find = "" } label: { Image(systemName: "xmark.circle.fill").foregroundStyle(.secondary) }.buttonStyle(.plain).accessibilityLabel("Clear")
                    }
                }
                .padding(.horizontal, 13).frame(width: 220, height: 36).glass(.capsule)
                .background { Button("Find a style") { finding = true }.keyboardShortcut("f").opacity(0).accessibilityHidden(true) }
                Shut(act: close)
            }
            .padding(.horizontal, 32).padding(.top, 8).padding(.bottom, 12)
            if find.isEmpty { ShelfRow(cutter: cutter, open: $shelf).padding(.horizontal, 26).padding(.bottom, 12) }
            ScrollView {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 220, maximum: 380), spacing: 14)], spacing: 14) {
                    if find.isEmpty, shelf == Shelf.of(cutter.kind).first { plus }
                    ForEach(find.isEmpty && shelf == Shelf.of(cutter.kind).first ? skills : []) { skill in
                        let on = cutter.skills.contains(skill)
                        StyleCard(name: skill.name, line: skill.line, source: .stills(skill.stills), chosen: on, words: skill.opening) {
                            if on { cutter.skills.removeAll { $0 == skill } } else { cutter.skills.append(skill) }
                        }
                        .contextMenu {
                            Button("Show in Finder", systemImage: "folder") { NSWorkspace.shared.activateFileViewerSelecting([skill.folder]) }
                            Button("Move to Trash", systemImage: "trash") {
                                cutter.skills.removeAll { $0 == skill }
                                SkillStore.remove(skill)
                                skills = SkillStore.all()
                            }
                        }
                    }
                    .opacity(cutter.kind == .quick ? 0.45 : 1).disabled(cutter.kind == .quick)
                    ForEach(cards) { one in
                        StyleCard(name: one.name, line: one.line, source: one.source, chosen: one.chosen, shot: one.shot, pick: one.pick).help(one.more.isEmpty ? one.line : one.more)
                    }
                }
                .padding(.horizontal, 32).padding(.vertical, 3).padding(.bottom, 20)
                if !find.isEmpty, cards.isEmpty {
                    Text("Nothing called that. Try a feeling, like calm, or a thing, like map.").font(.system(size: 15)).foregroundStyle(.secondary).padding(.top, 30)
                }
            }
            .id(find.isEmpty ? shelf.rawValue : "found")
            .scrollEdgeEffectStyle(.soft, for: .bottom)
            bar
        }
        .onAppear { settle() }.onChange(of: cutter.kind) { settle() }
        .sheet(isPresented: $adding) { AgentSheet { if Desk.shared.current == .agent { use(.agent) } } }
        .fileImporter(isPresented: $opening, allowedContentTypes: SkillStore.types, allowsMultipleSelection: true) {
            if case .success(let files) = $0 { add(files) }
        }
        .dropDestination(for: URL.self) { files, _ in
            add(files)
            return !files.isEmpty
        } isTargeted: { over = $0 }
        .overlay {
            if over {
                RoundedRectangle(cornerRadius: 28).strokeBorder(Color.accentColor, lineWidth: 4).background(.regularMaterial, in: .rect(cornerRadius: 28)).overlay {
                    VStack(spacing: 8) {
                        Image(systemName: "arrow.down.to.line").font(.system(size: 34, weight: .bold))
                        Text("Drop it. Gibbon will copy the style.").font(.system(size: 24, weight: .bold)).tracking(-0.4)
                    }
                }.padding(12).allowsHitTesting(false)
            }
        }
    }

    /// Always the first tile, so nobody has to find it.
    private var plus: some View {
        Button { opening = true } label: {
            VStack(spacing: 7) {
                if busy { ReelSpin(size: 40) } else { Image(systemName: "plus").font(.system(size: 26, weight: .bold)) }
                Text(busy ? "Studying it" : "Add a style").font(.system(size: 15, weight: .bold))
                Text("A video you love, or a skill file").font(.system(size: 12)).foregroundStyle(.secondary).multilineTextAlignment(.center)
            }
            .padding(12).frame(maxWidth: .infinity, minHeight: 172, maxHeight: .infinity).background(Sloosh.card, in: .rect(cornerRadius: 12))
            .overlay { RoundedRectangle(cornerRadius: 12).strokeBorder(Color.primary.opacity(0.35), style: StrokeStyle(lineWidth: 1.5, dash: [6, 5])) }
            .contentShape(.rect)
        }
        .buttonStyle(Press()).disabled(busy).help("Drop files anywhere on this page too.")
    }

    private var bar: some View {
        VStack(alignment: .leading, spacing: 12) {
            if cutter.kind != .quick {
                TextField("Anything Gibbon should know?", text: $cutter.wish, axis: .vertical).textFieldStyle(.plain).font(.system(size: 15)).lineLimit(1...3)
                    .padding(.horizontal, 13).padding(.vertical, 10).background(Sloosh.quiet, in: .rect(cornerRadius: 13))
            }
            if naming {
                TextField("my-agent --print", text: $command).textFieldStyle(.plain).font(.system(size: 13, design: .monospaced)).padding(11).background(
                    Sloosh.quiet, in: .rect(cornerRadius: 13)
                ).onSubmit {
                    Engine.command = command
                    naming = false
                    use(command.isEmpty ? .claudeApp : .other)
                }.help("Any command that reads a question and prints an answer. Press return to keep it.")
            }
            HStack(spacing: 8) {
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 8) { choices(full: true) }
                    HStack(spacing: 8) { choices(full: false) }
                }
                Spacer(minLength: 8)
                Button("Make it", systemImage: cutter.kind.icon) {
                    cutter.remember()
                    cutter.start()
                }.buttonStyle(GlassKey(main: true, tall: true)).keyboardShortcut(.defaultAction)
            }
        }
        .padding(16).glass(.rect(cornerRadius: 26)).padding(.horizontal, 24).padding(.bottom, 20)
    }

    @ViewBuilder private func choices(full: Bool) -> some View {
        Pill(title: cutter.shape.name, icon: cutter.shape == .tall ? "rectangle.portrait" : cutter.shape == .square ? "square" : "rectangle") {
            ForEach(FilmShape.allCases) { shape in Button("\(shape.name), \(shape.rawValue)") { cutter.shape = shape } }
            Divider()
            Toggle("Save in 4K", isOn: Binding(get: { cutter.pixels > 1920 }, set: { cutter.pixels = $0 ? 3840 : 1920 }))
        }
        Pill(title: cutter.bed?.name ?? "Music that fits", icon: "music.note") {
            Button("Music that fits the look") { cutter.bed = nil }
            Divider()
            ForEach(Bed.allCases) { one in Button(one.name) { cutter.bed = one } }
        }
        if cutter.kind == .quick {
            Pill(title: cutter.quickSeconds == 0 ? "All the good bits" : "Best \(cutter.quickSeconds) sec", icon: "timer") {
                Button("Keep all the good bits") { cutter.quickSeconds = 0 }
                ForEach([15, 30, 60, 90], id: \.self) { n in Button("Best \(n) seconds") { cutter.quickSeconds = n } }
            }
        } else {
            Pill(title: "\(cutter.seconds) sec", icon: "timer") {
                ForEach([20, 30, 45, 60, 90], id: \.self) { n in Button("About \(n) seconds") { cutter.seconds = n } }
            }
            Pill(title: engine.name, icon: "sparkle", mark: Mark(engine)) {
                ForEach([Engine.claudeApp, .chatgptApp]) { choice in agent("\(choice.name) app", choice) }
                if Desk.shared.hasMet(Engine.agent) { agent(Engine.agent.name, .agent) }
                Divider()
                ForEach([Engine.claude, .codex]) { choice in agent("\(choice.name), in the background", choice) }
                if !Engine.command.isEmpty { Button("Your agent") { use(.other) } }
                Divider()
                Button("Add Muse Code, Cursor or another agent…", systemImage: "plus") { adding = true }
                Button("Run a command instead…", systemImage: "terminal") { naming = true }
            }
            if cutter.kind == .immersive {
                Pill(title: "Up to \(cutter.credits) credits", icon: "film") {
                    Section("Who films it") {
                        ForEach(ClipModel.allCases) { model in
                            Button("\(model.name), about \(model.perSecond.formatted()) credits a second") { cutter.clips = model }
                        }
                    }
                    Section("Spend at most") { ForEach([10, 20, 40, 80, 150], id: \.self) { n in Button("\(n) credits") { cutter.credits = n } } }
                }.help("\(engine.name) is told to stay under \(cutter.credits) credits. Your daily limit in Sloosh is what holds.")
            } else if full {
                Pill(title: cutter.depth.name, icon: "cube") {
                    ForEach(Depth.allCases) { depth in Button(depth == .ready ? "Ready-made scenes, fastest" : depth.name) { cutter.depth = depth } }
                }.help("How deep the new scenes look")
            }
        }
        if cloud.isConfigured {
            Toggle(isOn: $cutter.wantsLink) { Label("Make a link", systemImage: "link").font(.system(size: 13, weight: .medium)) }.toggleStyle(.checkbox)
                .help("Puts the film on your own storage when it is done. Anyone with the link can watch.")
        }
    }

    private func agent(_ title: String, _ choice: Engine) -> some View {
        Button { use(choice) } label: { Label { Text(title) } icon: { if let image = (choice.logo ?? (choice == .agent ? Desk.shared.guest?.logo : nil))?.image { Image(nsImage: image) } else { Image(systemName: "terminal") } } }
    }
    private func use(_ choice: Engine) {
        cutter.engine = choice
        Engine.preferred = choice
    }
    /// Each edit has its own shelves. Start on the first one.
    private func settle() { if !Shelf.of(cutter.kind).contains(shelf) || cutter.kind != .quick { shelf = Shelf.of(cutter.kind)[0] } }
    /// The open shelf, or everything that fits the search, whichever shelf it lies on.
    private var cards: [Shelf.Card] {
        let words = find.split(separator: " ").map(String.init)
        guard !words.isEmpty else { return shelf.cards(cutter) }
        return Shelf.of(cutter.kind).filter { $0 != .starters }.flatMap { $0.cards(cutter) }.filter { $0.fits(words) }
    }
    /// What the film will be made of, in a line.
    private var chosen: String? {
        let look = Look.all.first { $0.id == cutter.look }?.name, parts = [cutter.template?.name ?? cutter.style?.name, cutter.kind == .quick ? nil : look.map { "in \($0)" }, Caption.named(cutter.caption).map { "with \($0.name) captions" }]
        return parts[0] == nil && cutter.caption == nil && look == nil ? nil : parts.compactMap(\.self).joined(separator: ", ")
    }
    private var help: String {
        if let chosen { return chosen + (cutter.skills.isEmpty ? "" : ", plus \(cutter.skills.map(\.name).joined(separator: ", "))") }
        switch cutter.kind {
        case .quick: return "Pick how it should look. The cutting happens on this Mac."
        case .agentic: return "Pick a style. \(engine.name) draws the film on your own plan."
        case .immersive: return "Pick a world. \(engine.name) builds it, Sloosh films it."
        }
    }
    private func add(_ files: [URL]) {
        guard !files.isEmpty else { return }
        busy = true
        trouble = ""
        Task {
            for file in files {
                do {
                    let one = try await SkillStore.add(file)
                    // A style of one's own needs someone to read it, and Quick has nobody.
                    if cutter.kind == .quick { cutter.kind = .agentic }
                    cutter.skills.removeAll { $0.name == one.name }
                    cutter.skills.append(one)
                } catch { trouble = error.localizedDescription }
            }
            skills = SkillStore.all()
            busy = false
        }
    }
}

// MARK: - Three: the wait

private struct WaitStep: View {
    let cutter: Cutter, close: () -> Void
    @State private var words: CGFloat = 330
    @State private var live = false

    var body: some View {
        GeometryReader { room in
            let edge = room.safeAreaInsets
            ZStack(alignment: .bottom) {
                WaitRoom(
                    act: step.act, value: step.value, drafts: cutter.drafts, spot: CGRect(x: edge.leading, y: edge.top, width: room.size.width, height: max(60, room.size.height - words)), live: $live)
                    .ignoresSafeArea().accessibilityHidden(true)
                VStack(spacing: 0) {
                    Text("Yeah, working on it.").font(.system(size: 44, weight: .bold)).tracking(-1.4)
                    Text(cutter.kind == .quick ? "This one is quick. Hang on." : "This is going to take a little while.\nI'll share it with you once it's done.")
                        .font(.system(size: 18, weight: .medium)).multilineTextAlignment(.center).opacity(0.8).padding(.top, 6)
                    if case .working(let text, let value) = cutter.stage { progress(text, value).padding(.top, 20) }
                    if !cutter.drafts.isEmpty, !live { drafts(room.size.width).padding(.top, 14) }
                    foot.padding(.top, 16)
                }
                .padding(.bottom, 24).frame(maxWidth: .infinity).onGeometryChange(for: CGFloat.self) { $0.size.height } action: { words = $0 }
            }
            .overlay(alignment: .topTrailing) { Shut(act: close).padding(.horizontal, 32).padding(.top, 8) }
        }
    }

    private var step: (act: WaitAct, value: Double?) {
        guard case .working(let text, let value) = cutter.stage else { return (.think, nil) }
        return (WaitAct.of(text, chat: cutter.waitsForChat), value)
    }
    private func progress(_ text: String, _ value: Double?) -> some View {
        VStack(spacing: 10) {
            HStack(spacing: 10) {
                Text(cutter.waitsForChat ? "Over to \(cutter.engine.name)" : text).font(.system(size: 15, weight: .semibold)).lineLimit(1).contentTransition(.opacity)
                Spacer(minLength: 12)
                TimelineView(.periodic(from: cutter.began, by: 1)) { now in
                    let s = max(0, Int(now.date.timeIntervalSince(cutter.began)))
                    Text(String(format: "%d:%02d", s / 60, s % 60)).font(.system(size: 14, weight: .medium)).monospacedDigit().opacity(0.7)
                }
            }
            ProgressBar(value: value).frame(height: 6)
            if cutter.waitsForChat {
                HStack(spacing: 10) {
                    Text("Press send in \(cutter.engine.name): \u{201C}\(Engine.line)\u{201D}").font(.system(size: 14)).fixedSize(horizontal: false, vertical: true)
                    Spacer()
                    // Gibbon can't open an agent it has only heard from, but the line is one press away.
                    if cutter.engine == .agent {
                        Button("Copy the line", systemImage: "doc.on.doc") { cutter.engine.openChat() }.buttonStyle(GlassKey(main: true))
                    } else {
                        Button("Open \(cutter.engine.name)", systemImage: "arrow.up.right") { cutter.engine.openChat() }.buttonStyle(GlassKey(main: true))
                    }
                }.padding(.top, 4)
            }
        }
        .padding(.horizontal, 18).padding(.vertical, 14).frame(width: 460).glassEffect(.regular, in: .rect(cornerRadius: 22))
    }

    /// The film turning up, picture by picture.
    private func drafts(_ width: CGFloat) -> some View {
        let tall = cutter.shape == .tall
        let size = tall ? CGSize(width: 45, height: 80) : cutter.shape == .square ? CGSize(width: 74, height: 74) : CGSize(width: 122, height: 69)
        let fits = max(1, Int((width - 64) / (size.width + 8)))
        return HStack(spacing: 8) {
            ForEach(cutter.drafts.suffix(fits)) { draft in
                Image(decorative: draft.picture, scale: 1).resizable().scaledToFill().frame(width: size.width, height: size.height).clipShape(.rect(cornerRadius: 9))
                    .overlay { RoundedRectangle(cornerRadius: 9).strokeBorder(.white.opacity(0.25)) }.transition(.opacity)
            }
        }
        .animation(.easeOut(duration: 0.25), value: cutter.drafts.count)
        .help("Rough drafts for now. The real ones are much sharper.").accessibilityLabel("\(cutter.drafts.count) rough drafts")
    }

    private var foot: some View {
        VStack(spacing: 10) {
            HStack(spacing: 10) {
                Button("Stop", systemImage: "stop.fill") { cutter.cancel() }.buttonStyle(GlassKey())
                Button("Do something else", systemImage: "arrow.down.right.and.arrow.up.left") { close() }.buttonStyle(GlassKey())
                    .help("Gibbon keeps going, and comes to find you.")
            }
            if !cutter.sent.isEmpty {
                Text("Sent to \(cutter.engine.name): \(cutter.sent.formatted(.list(type: .and))). The video itself stays here.").font(.system(size: 12)).opacity(0.65)
                    .multilineTextAlignment(.center).padding(.horizontal, 32)
            }
        }
    }

    private struct ProgressBar: View {
        let value: Double?
        @Environment(\.accessibilityReduceMotion) private var still
        var body: some View {
            GeometryReader { room in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.primary.opacity(0.16))
                    if let value {
                        Capsule().fill(Color.primary).frame(width: max(6, room.size.width * min(1, max(0, value)))).animation(.easeOut(duration: 0.3), value: value)
                    } else {
                        TimelineView(.animation(minimumInterval: 1 / 30, paused: still)) { now in
                            let t = (sin(now.date.timeIntervalSinceReferenceDate * 1.9) + 1) / 2
                            Capsule().fill(Color.primary).frame(width: room.size.width * 0.28).offset(x: room.size.width * 0.72 * t)
                        }
                    }
                }
            }
        }
    }
}

// MARK: - When Gibbon needs something first

private struct AskStep: View {
    let cutter: Cutter, close: () -> Void
    @State private var adding = false

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack {
                Text(title).font(.system(size: 26, weight: .bold)).tracking(-0.6)
                Spacer()
                Shut(act: close)
            }
            switch cutter.stage {
            case .failed(let text): failed(text)
            case .needsSignIn(let engine): signIn(engine)
            case .signingIn(let engine):
                waiting(
                    engine == .claudeApp
                        ? "Press Install in Claude. Gibbon notices by itself and gets going."
                        : engine == .chatgptApp
                            ? "Gibbon is in ChatGPT's settings now. Quit ChatGPT, open it again, and Gibbon gets going by itself."
                            : engine == .agent ? "Add Gibbon to your agent, then open it. Gibbon notices when it says hello and gets going."
                            : "Finish signing in to \(engine.name) in your browser. Gibbon notices by itself and gets going.")
            case .needsSloosh(let engine): sloosh(engine)
            case .connecting: waiting("Say yes to Sloosh in your browser. Gibbon notices by itself and gets going.")
            default: EmptyView()
            }
        }
        .padding(24).frame(width: 520).glassEffect(.regular, in: .rect(cornerRadius: 30)).shadow(color: .black.opacity(0.3), radius: 40, y: 16)
    }
    private var title: String {
        switch cutter.stage {
        case .failed: "Gibbon slipped"
        case .needsSignIn: "Who should draw it?"
        case .signingIn(let engine): "Waiting for \(engine.name)"
        default: "Hand Gibbon a paintbrush"
        }
    }

    private func row(_ pose: String, _ text: String) -> some View {
        HStack(spacing: 18) {
            GibbonDisc(pose: pose, size: 112)
            Text(text).font(.system(size: 15)).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true).textSelection(.enabled)
        }
    }
    private var back: some View { Button("Go back", systemImage: "arrow.left") { cutter.chooseAgain() }.buttonStyle(GlassKey(tall: true)) }

    /// Both doors at once. Picking one opens its own sign-in, and the film starts by itself afterwards.
    @ViewBuilder private func signIn(_ engine: Engine) -> some View {
        let other = !engine.isApp
        let chat = engine == .codex || engine == .chatgptApp
        row(
            "camera",
            other
                ? "Pick the one you already have. Your own plan does the drawing. Gibbon never sees a password."
                : "Pick the chat you already use. Add Gibbon to it once, and from then on you just ask. No new account, no password.")
        HStack(spacing: 10) {
            door("Claude", .claude, first: !chat) { cutter.signIn(other ? .claude : .claudeApp) }
            door("ChatGPT", .openai, first: chat) { cutter.signIn(other ? .codex : .chatgptApp) }
        }
        HStack(spacing: 8) {
            back
            Spacer()
            Button { adding = true } label: { HStack(spacing: 7) { Mark(.meta); Mark(.cursor); Text("Another agent") } }.buttonStyle(GlassKey(tall: true)).help("Muse Code, Cursor, VS Code, or anything that speaks MCP")
        }
        .sheet(isPresented: $adding, onDismiss: { if Desk.shared.hasMet(Engine.agent) { cutter.signIn(.agent) } }) { AgentSheet { if Desk.shared.current == .agent { adding = false } } }
    }
    private func door(_ name: String, _ logo: Logo, first: Bool, _ act: @escaping () -> Void) -> some View {
        Button(action: act) {
            VStack(spacing: 10) {
                Mark(logo, size: 40)
                Text("Use \(name)").font(.system(size: 17, weight: .bold))
            }
            .frame(maxWidth: .infinity).frame(height: 112).contentShape(.rect)
        }
        .buttonStyle(.plain).glassEffect(.regular.interactive(), in: .rect(cornerRadius: 22))
        .overlay { if first { RoundedRectangle(cornerRadius: 22).strokeBorder(.primary.opacity(0.35), lineWidth: 1.5) } }
        .keyboardShortcut(first ? .defaultAction : nil)
    }
    @ViewBuilder private func waiting(_ text: String) -> some View {
        ZStack(alignment: .top) {
            RoundedRectangle(cornerRadius: 18).fill(Sloosh.quiet)
            HangingGibbon(height: 150)
        }.frame(height: 176).clipShape(.rect(cornerRadius: 18))
        Text(text).font(.system(size: 15)).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
        HStack {
            Spacer()
            Button("Never mind", systemImage: "xmark") { cutter.cancel() }.buttonStyle(GlassKey(tall: true))
        }
    }
    @ViewBuilder private func sloosh(_ engine: Engine) -> some View {
        row("film", "\(engine.name) needs your Sloosh account to make pictures and clips. Set a daily limit in Sloosh first, so nobody goes bananas.")
        HStack {
            back
            Spacer()
            Button("Connect Sloosh", systemImage: "link") { cutter.connectSloosh(engine) }.buttonStyle(GlassKey(main: true, tall: true))
        }
    }
    @ViewBuilder private func failed(_ text: String) -> some View {
        row("sit", text)
        HStack(spacing: 8) {
            Spacer()
            back
            Button("Try again", systemImage: "arrow.clockwise") { cutter.start() }.buttonStyle(GlassKey(main: true, tall: true))
        }
    }
}
