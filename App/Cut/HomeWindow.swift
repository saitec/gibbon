//  HomeWindow.swift
//  The window: Apple's own glass sidebar on the left, and everything else on one see-through page.

import AVFoundation
import SwiftUI

struct HomeWindow: View {
    @State private var window: NSWindow?
    /// The scene outlives its window, so closing has to empty it. Otherwise a film would keep talking.
    @State private var open = true

    var body: some View {
        Group { if open { HomeRoom(window: window) } else { Color.clear } }
            .frame(minWidth: 860, minHeight: 640)
            .onAppear { open = true }
            .onWindowChange {
                window = $0
                $0?.isOpaque = false
                $0?.backgroundColor = .clear
                if Home.shared.posed == nil { PreviewWindowCaptureExclusion.shared.register(window: $0) }
            }
            .onReceive(NotificationCenter.default.publisher(for: NSWindow.willCloseNotification)) { note in
                guard let closing = note.object as? NSWindow, closing === window else { return }
                open = false
                Task { await CaptureLibraryThumbnails.shared.removeAll() }
            }
    }
}

private struct HomeRoom: View {
    let window: NSWindow?
    @Bindable private var home = Home.shared
    @Bindable private var model = CaptureLibraryModel.shared
    @State private var history = ScreenshotHistoryStore.shared
    @State private var projects = RecordingProjectStore.shared
    @State private var columns = NavigationSplitViewVisibility.all
    @Environment(\.colorScheme) private var scheme

    init(window: NSWindow?) { self.window = window }

    var body: some View {
        NavigationSplitView(columnVisibility: $columns) {
            Pane(home: home, model: model).navigationSplitViewColumnWidth(min: 230, ideal: 270, max: 340)
        } detail: {
            page.frame(maxWidth: .infinity, maxHeight: .infinity)
                .background { SeeThrough().overlay(Color.black.opacity(scheme == .dark ? 0.28 : 0)).ignoresSafeArea() }
                .toolbar(removing: .title).toolbarBackgroundVisibility(.hidden, for: .windowToolbar)
        }
        .onAppear {
            AppActivationPolicy.enter()
            CaptureLibraryIndex.shared.start()
            model.windowDidOpen()
            model.scope = .kind(.all)
            if home.posed == nil { model.refresh() }
            home.recount()
        }
        .onDisappear {
            AppActivationPolicy.leave()
            model.windowDidClose()
        }
        .onReceive(NotificationCenter.default.publisher(for: NSWindow.didBecomeKeyNotification)) { note in
            if let key = note.object as? NSWindow, key === window, home.posed == nil {
                model.refresh()
                home.recount()
            }
        }
        .onChange(of: history.items) { _, _ in model.refresh() }
        .onChange(of: projects.projects) { _, _ in model.refresh() }
        .onChange(of: model.items) { _, _ in home.recount() }
        .alert("Move it to the Trash?", isPresented: Binding(get: { !model.pendingTrash.isEmpty }, set: { if !$0 { model.pendingTrash = [] } })) {
            Button("Move to Trash", role: .destructive) {
                model.movePendingItemsToTrash()
                if case .item = home.place { home.place = .everything }
            }
            Button("Keep it", role: .cancel) { model.pendingTrash = [] }
        } message: {
            Text("The recording and its films go together. Anything you saved or shared stays where it is.")
        }
        .alert("That did not work", isPresented: Binding(get: { model.errorMessage != nil }, set: { if !$0 { model.errorMessage = nil } })) {
            Button("OK") { model.errorMessage = nil }
        } message: {
            Text(model.errorMessage ?? "")
        }
    }

    @ViewBuilder private var page: some View {
        if case .item(let id) = home.place, model.searchText.isEmpty {
            if let item = home.item(id) {
                if item.isVideo, let film = home.film, home.review(film) != nil { ReviewPage(item: item, home: home, film: film).id(film) } else if item.isVideo { WatchPage(item: item, home: home).id(id) } else { PicturePage(item: item, home: home).id(id) }
            } else {
                VStack(spacing: 12) {
                    ReelSpin(size: 56)
                    Text("Fetching it").foregroundStyle(.secondary)
                }
            }
        } else {
            Wall(home: home, model: model)
        }
    }
}

/// Shows whatever is behind the window, softly.
struct SeeThrough: NSViewRepresentable {
    func makeNSView(context: Context) -> NSVisualEffectView {
        let view = NSVisualEffectView()
        view.material = .hudWindow
        view.blendingMode = .behindWindow
        view.state = .active
        return view
    }
    func updateNSView(_ view: NSVisualEffectView, context: Context) {}
}

// MARK: - The pane

struct Pane: View {
    let home: Home
    @Bindable var model: CaptureLibraryModel
    @State private var naming: UUID?
    @State private var twist = Twist()
    @State private var folded: Set<String> = []
    @Environment(\.accessibilityReduceMotion) private var still

    enum Spot: Hashable {
        case everything, folder(UUID), item(String), film(String, URL?)
    }
    private var spot: Binding<Spot?> { Binding { twist.spot(home) } set: { model.searchText = ""; twist.go($0, home) } }

    private var days: [(String, [CaptureLibraryItem])] {
        let calendar = Calendar.current
        let loose = home.items.filter { home.folder(holding: $0.id) == nil }.sorted { $0.createdAt > $1.createdAt }
        let groups = Dictionary(grouping: loose) { item in
            calendar.isDateInToday(item.createdAt) ? "Today" : calendar.isDateInYesterday(item.createdAt) ? "Yesterday" : "Earlier"
        }
        return ["Today", "Yesterday", "Earlier"].compactMap { day in groups[day].map { (day, $0) } }
    }

    var body: some View {
        List(selection: spot) {
            HStack(spacing: 10) { Image(systemName: "square.grid.2x2").frame(width: 20); Text("Everything"); Spacer(minLength: 0) }.padding(.leading, 2).font(.system(size: 15)).contentShape(.rect).background(NoBlue()).simultaneousGesture(tap(.everything)).listRowBackground(glow(.everything)).tag(Spot.everything)
                .dropDestination(for: String.self) { ids, _ in
                    ids.forEach { home.put($0, in: nil) }
                    return true
                }
            ForEach(home.folders) { folder in
                Section {
                    FolderName(folder: folder, home: home, open: twist.isOpen(.folder(folder.id)), naming: $naming)
                        .simultaneousGesture(tap(.folder(folder.id)), isEnabled: naming != folder.id).listRowBackground(glow(.folder(folder.id))).tag(Spot.folder(folder.id))
                        .accessibilityAction(named: "Open or close") { twist.set(.folder(folder.id), open: !twist.isOpen(.folder(folder.id))) }
                    if twist.isOpen(.folder(folder.id)) { ForEach(home.things(in: folder)) { rows($0) } }
                }
            }
            ForEach(days, id: \.0) { day, items in
                Section {
                    Button { withAnimation(still ? nil : .smooth(duration: 0.22)) { if folded.remove(day) == nil { folded.insert(day) } } } label: { Quiet(name: day, open: !folded.contains(day)) }
                        .buttonStyle(.plain).accessibilityValue(folded.contains(day) ? "Closed" : "Open").selectionDisabled()
                    if !folded.contains(day) { ForEach(items) { rows($0) } }
                }
            }
        }
        .listStyle(.sidebar).environment(\.defaultMinListRowHeight, 34)
        .onChange(of: home.place, initial: true) { _, _ in twist.arrived(home) }
        .onChange(of: home.film) { _, _ in twist.arrived(home) }
        .safeAreaBar(edge: .top) { PaneTop(home: home, model: model, naming: $naming) }
        .safeAreaBar(edge: .bottom) { PassSheet { PaneFoot() } }
    }

    private func glow(_ row: Spot) -> some View {
        RoundedRectangle(cornerRadius: 9).fill(.primary.opacity(twist.spot(home) == row ? 0.13 : 0)).padding(.horizontal, 10)
    }
    private func tap(_ spot: Spot) -> some Gesture { TapGesture().onEnded { twist.tapped(spot, home) } }

    /// A recording works like a folder too. It opens when you go there and stays open until you close it, so nothing else moves.
    @ViewBuilder private func rows(_ item: CaptureLibraryItem) -> some View {
        let films = home.films[item.id] ?? []
        row(item, films: films).listRowBackground(glow(.item(item.id))).tag(Spot.item(item.id)).simultaneousGesture(tap(.item(item.id)), isEnabled: !films.isEmpty)
        if !films.isEmpty, twist.isOpen(.item(item.id)) {
            Faded("Recording").font(.system(size: 14)).padding(.leading, 18).listRowBackground(glow(.film(item.id, nil))).tag(Spot.film(item.id, nil))
            ForEach(films, id: \.self) { film in Faded(filmName(film)).font(.system(size: 14)).padding(.leading, 18).listRowBackground(glow(.film(item.id, film))).tag(Spot.film(item.id, film)) }
        }
    }
    private func row(_ item: CaptureLibraryItem, films: [URL]) -> some View {
        HStack(spacing: 6) {
            Faded(item.title)
            if !films.isEmpty { Chevron(open: twist.isOpen(.item(item.id))) }
            Spacer(minLength: 0)
            if working(item) { ReelSpin(size: 15) }
        }
        .font(.system(size: 15)).contentShape(.rect).draggable(item.id).contextMenu { ItemMenu(item: item, home: home, model: model) }
        .accessibilityElement(children: .combine)
        .accessibilityValue(films.isEmpty ? "" : films.count == 1 ? "1 film" : "\(films.count) films")
    }
    private func working(_ item: CaptureLibraryItem) -> Bool {
        guard let cutter = TinyWindow.shared.cutter, Home.id(cutter.take.session) == item.id, case .working = cutter.stage else { return false }
        return true
    }
}

/// What is open in the pane, and which row is lit. Click a row to go there and open it. Click it again to close it.
@MainActor @Observable
final class Twist {
    typealias Spot = Pane.Spot
    private var shut: Set<UUID> = []
    private var opened: Set<String> = []
    /// The row that was clicked stays lit, even when it leads to the newest film one row down.
    private var picked: Spot?
    /// Lit already, while the page behind it is still on its way.
    private var next: Spot?
    @ObservationIgnored private(set) var trip: Task<Void, Never>?
    /// The click that brings you to a row must not also close it, whichever of the two the list tells us first.
    @ObservationIgnored private var came: Spot?
    @ObservationIgnored private var touched: Spot?
    @ObservationIgnored var byMouse = { [.leftMouseDown, .leftMouseUp, .leftMouseDragged].contains(NSApp.currentEvent?.type) }

    func isOpen(_ spot: Spot) -> Bool {
        switch spot { case .folder(let id): !shut.contains(id); case .item(let id): opened.contains(id); default: false }
    }
    func set(_ spot: Spot, open: Bool) {
        switch spot {
        case .folder(let id): if open { shut.remove(id) } else { shut.insert(id) }
        case .item(let id): if open { opened.insert(id) } else { opened.remove(id) }
        default: break
        }
    }
    func open(_ spot: Spot) -> Binding<Bool> { Binding { self.isOpen(spot) } set: { self.set(spot, open: $0) } }

    func spot(_ home: Home) -> Spot {
        if let next { return next }
        switch home.place {
        case .everything: return .everything
        case .folder(let id): return .folder(id)
        case .item(let id):
            let films = home.films[id] ?? []
            // A lit row that is folded away would leave nothing lit.
            if films.isEmpty || !opened.contains(id) || (picked == .item(id) && home.film == films.first) { return .item(id) }
            return .film(id, home.film)
        }
    }
    func go(_ now: Spot?, _ home: Home) {
        guard let now else { return }
        came = byMouse() && touched != now ? now : nil
        touched = nil
        picked = now
        next = now
        // Building a page takes a few frames. The row lights up first, and rows you only pass on the way never build theirs.
        trip?.cancel()
        trip = Task {
            try? await Task.sleep(for: .milliseconds(12))
            guard !Task.isCancelled else { return }
            next = nil
            travel(now, home)
        }
    }
    private func travel(_ now: Spot, _ home: Home) {
        switch now {
        case .everything: home.place = .everything
        case .folder(let id): home.place = .folder(id)
        case .item(let id): if let item = home.item(id) { home.open(item) }
        case .film(let id, let film):
            home.place = .item(id)
            home.watch(film)
        }
    }
    func tapped(_ row: Spot, _ home: Home) {
        defer { came = nil }
        guard came != row else { return }
        // The list sometimes says so late. The click counts now.
        guard spot(home) == row else { go(row, home); came = nil; touched = row; return }
        withAnimation(NSWorkspace.shared.accessibilityDisplayShouldReduceMotion ? nil : .smooth(duration: 0.22)) { set(row, open: !isOpen(row)) }
    }
    /// Got here some other way: a card on the wall, or a film that is ready.
    func arrived(_ home: Home) {
        guard case .item(let id) = home.place, home.films[id]?.isEmpty == false, last != Pair(id: id, film: home.film) else { return }
        last = Pair(id: id, film: home.film)
        withAnimation(NSWorkspace.shared.accessibilityDisplayShouldReduceMotion ? nil : .smooth(duration: 0.22)) { _ = opened.insert(id) }
    }
    private struct Pair: Equatable { let id: String, film: URL? }
    @ObservationIgnored private var last: Pair?
}

/// macOS paints the row you're on in solid blue. We paint our own, softer, so its paint is switched off.
private struct NoBlue: NSViewRepresentable {
    func makeNSView(context: Context) -> Finder { Finder() }
    func updateNSView(_ view: Finder, context: Context) { view.calm() }
    final class Finder: NSView {
        private var watch: NSKeyValueObservation?
        override func viewDidMoveToWindow() { super.viewDidMoveToWindow(); calm() }
        override func hitTest(_ point: NSPoint) -> NSView? { nil }
        func calm() {
            var up = superview
            while let view = up, !(view is NSTableView) { up = view.superview }
            guard watch == nil, let list = up as? NSTableView else { return }
            list.selectionHighlightStyle = .none
            // SwiftUI may put it back when the list changes.
            watch = list.observe(\.selectionHighlightStyle) { list, _ in
                MainActor.assumeIsolated { if list.selectionHighlightStyle != .none { list.selectionHighlightStyle = .none } }
            }
        }
    }
}

private struct Chevron: View {
    let open: Bool
    var body: some View {
        Image(systemName: "chevron.right").font(.system(size: 10, weight: .semibold)).foregroundStyle(.secondary).rotationEffect(.degrees(open ? 90 : 0)).accessibilityHidden(true)
    }
}

/// The name of a section: grey, small, and it folds.
private struct Quiet: View {
    let name: String, open: Bool
    var body: some View {
        HStack(spacing: 6) {
            Faded(name).font(.system(size: 13, weight: .medium)).foregroundStyle(.secondary)
            Chevron(open: open)
            Spacer(minLength: 0)
        }
        .contentShape(.rect)
    }
}

/// One line that melts away at the edge instead of ending in dots.
private struct Faded: View {
    let text: String
    init(_ text: String) { self.text = text }
    var body: some View {
        ViewThatFits(in: .horizontal) {
            Text(text).fixedSize()
            Text(text).lineLimit(1).hidden().frame(maxWidth: .infinity, alignment: .leading)
                .overlay(alignment: .leading) { Text(text).fixedSize() }
                .mask { HStack(spacing: 0) { Color.black; LinearGradient(colors: [.black, .clear], startPoint: .leading, endPoint: .trailing).frame(width: 24) } }
        }
        .accessibilityElement().accessibilityLabel(text)
    }
}

/// What you can do, in plain rows. Record turns into Stop, with the time, while a take is running.
private struct PaneTop: View {
    let home: Home
    @Bindable var model: CaptureLibraryModel
    @Binding var naming: UUID?
    @State private var recorder = ScreenRecordingManager.shared
    @State private var camera = CameraTake.shared
    @FocusState private var hunting: Bool
    private var busy: Bool { recorder.isActive || camera.isRunning }

    var body: some View {
        VStack(spacing: 0) {
            Button { busy ? OneKey.screen() : RecordingPickerPresenter.shared.show() } label: {
                if busy {
                    TimelineView(.periodic(from: .now, by: 1)) { _ in
                        line("stop.fill", "Stop  \(clock(camera.isRunning ? camera.elapsed : recorder.elapsedTime))").monospacedDigit().foregroundStyle(.red)
                    }
                } else {
                    line("record.circle", "Record")
                }
            }
            .help(busy ? "Stop" : "Pick what to record")
            if !busy { Button { CaptureCoordinator.shared.captureArea() } label: { line("viewfinder", "Screenshot") }.help("Take a screenshot") }
            search
            Button { naming = home.addFolder().id } label: { line("folder.badge.plus", "New folder") }
                .dropDestination(for: String.self) { ids, _ in
                    guard let first = ids.first else { return false }
                    naming = home.addFolder(holding: first).id
                    return true
                }
        }
        .buttonStyle(PaneButton()).padding(.horizontal, 10)
        .background { Button("Search") { hunting = true }.keyboardShortcut("f", modifiers: .command).hidden() }
    }
    private var search: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass").frame(width: 20)
            TextField("Search", text: $model.searchText, prompt: Text("Search").foregroundStyle(.primary)).textFieldStyle(.plain).focused($hunting)
                .onExitCommand { model.searchText = ""; hunting = false }
            if !model.searchText.isEmpty {
                Button("Clear", systemImage: "xmark.circle.fill") { model.searchText = "" }.labelStyle(.iconOnly).buttonStyle(.plain).foregroundStyle(.secondary)
            }
        }
        .font(.system(size: 15)).padding(.horizontal, 8).frame(height: 34)
        .background(.primary.opacity(hunting ? 0.08 : 0), in: .rect(cornerRadius: 9)).contentShape(.rect).onTapGesture { hunting = true }
        .help("Find anything you said")
    }
    private func line(_ icon: String, _ name: String) -> some View {
        HStack(spacing: 10) {
            Image(systemName: icon).frame(width: 20)
            Text(name)
            Spacer(minLength: 0)
        }
        .font(.system(size: 15))
    }
}

private struct PaneButton: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View { Row(configuration: configuration) }
    private struct Row: View {
        let configuration: Configuration
        @State private var over = false
        var body: some View {
            configuration.label.padding(.horizontal, 8).frame(height: 34).contentShape(.rect)
                .background(.primary.opacity(configuration.isPressed ? 0.14 : over ? 0.07 : 0), in: .rect(cornerRadius: 9)).onHover { over = $0 }
        }
    }
}

private struct PaneFoot: View {
    var body: some View {
        Button { SettingsWindowController.show(tab: .general) } label: {
            HStack(spacing: 10) {
                GibbonDisc(pose: "sit", size: 24)
                Text("Gibbon")
                Spacer(minLength: 0)
                Image(systemName: "gearshape").foregroundStyle(.secondary)
            }
            .font(.system(size: 15))
        }
        .buttonStyle(PaneButton()).help("Settings").accessibilityLabel("Settings")
    }
}

private struct FolderName: View {
    let folder: Home.Folder, home: Home, open: Bool
    @Binding var naming: UUID?
    @State private var name = ""
    @State private var over = false
    @FocusState private var typing: Bool
    var body: some View {
        Group {
            if naming == folder.id {
                TextField("Name", text: $name).font(.system(size: 13, weight: .medium)).focused($typing).onSubmit(finish).onExitCommand { naming = nil }
                    .onAppear {
                        name = folder.name
                        typing = true
                    }
                    .onChange(of: typing) { _, now in if !now { finish() } }
            } else {
                Quiet(name: folder.name, open: open)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading).contentShape(.rect)
        .background(.primary.opacity(over ? 0.1 : 0), in: .rect(cornerRadius: 8))
        .contextMenu {
            Button("Rename") { naming = folder.id }
            Button("Remove the folder") { home.removeFolder(folder.id) }
        }
        .dropDestination(for: String.self) { ids, _ in
            ids.forEach { home.put($0, in: folder.id) }
            return true
        } isTargeted: { over = $0 }
    }
    private func finish() {
        guard naming == folder.id else { return }
        home.rename(folder.id, to: name)
        naming = nil
    }
}

struct ItemMenu: View {
    let item: CaptureLibraryItem, home: Home, model: CaptureLibraryModel
    var body: some View {
        Menu("Move to") {
            ForEach(home.folders) { folder in Button(folder.name) { home.put(item.id, in: folder.id) } }
            if !home.folders.isEmpty { Divider() }
            Button("New folder") { home.addFolder(holding: item.id) }
            if home.folder(holding: item.id) != nil { Button("Take it out") { home.put(item.id, in: nil) } }
        }
        if !item.isVideo { Button("Edit by hand") { CaptureShelfPresenter.shared.onAnnotate?(item.fileURL) } }
        Button("Show in Finder") { NSWorkspace.shared.activateFileViewerSelecting([item.ownedURL]) }
        Divider()
        Button("Move to Trash", role: .destructive) { model.pendingTrash = [item] }
    }
}

func clock(_ seconds: Double) -> String {
    let s = Int(max(0, seconds.isFinite ? seconds : 0))
    return s >= 3600 ? String(format: "%d:%02d:%02d", s / 3600, s / 60 % 60, s % 60) : String(format: "%d:%02d", s / 60, s % 60)
}

// MARK: - Everything, or one folder

private struct Wall: View {
    let home: Home, model: CaptureLibraryModel
    enum Kind: String, CaseIterable { case all = "All", videos = "Recordings", pictures = "Screenshots" }
    @State private var kind = Kind.all
    @State private var across = 2

    private var folder: Home.Folder? { if case .folder(let id) = home.place { home.folder(id) } else { nil } }
    private var hunting: Bool { !model.searchText.isEmpty }
    private var pool: [CaptureLibraryItem] { hunting ? home.found : folder.map(home.things) ?? home.items }
    private var shown: [CaptureLibraryItem] {
        pool.filter { kind == .all || $0.isVideo == (kind == .videos) }.sorted { $0.createdAt > $1.createdAt }
    }
    private var mixed: Bool { Set(pool.map(\.isVideo)).count > 1 }

    var body: some View {
        Group {
            if pool.isEmpty { nothing } else {
                ScrollView {
                    VStack(alignment: .leading, spacing: 24) {
                        Text(hunting ? "Found \(shown.count)" : folder?.name ?? "Everything").font(.system(size: 48, weight: .bold)).tracking(-1.2)
                            .lineLimit(1)
                        LazyVGrid(columns: Array(repeating: GridItem(.flexible(maximum: 560), spacing: 24, alignment: .top), count: across), alignment: .leading, spacing: 32) {
                            ForEach(shown) { item in Card(item: item, home: home, model: model) }
                        }
                    }
                    .padding(.horizontal, 32).padding(.top, 4).padding(.bottom, 40)
                }
                // Counted from the whole window with the pane in it, so sliding the pane away never deals the cards out again.
                .onGeometryChange(for: Int.self) { max(1, Int(($0.size.width + $0.safeAreaInsets.leading + $0.safeAreaInsets.trailing - 270 - 40) / 324)) } action: { across = $0 }
                .scrollEdgeEffectStyle(.soft, for: .top)
            }
        }
        .toolbar {
            if mixed {
                ToolbarItem(placement: .primaryAction) {
                    Picker("Show", selection: $kind) { ForEach(Kind.allCases, id: \.self) { Text($0.rawValue).tag($0) } }.pickerStyle(.segmented)
                }
            }
        }
        .onChange(of: mixed) { _, now in if !now { kind = .all } }
    }

    private var nothing: some View {
        VStack(spacing: 10) {
            GibbonDisc(pose: "sit", size: 150).padding(.bottom, 14)
            Text(hunting ? "Nobody said that" : folder == nil ? "Say something" : "Room for plenty").font(.system(size: 44, weight: .bold)).tracking(-1)
            Text(
                hunting
                    ? "Try another word. Gibbon looks through names and everything you said."
                    : folder == nil ? "Record your screen and talk. Gibbon does the rest." : "Drag a recording in from the left."
            )
            .font(.system(size: 17)).foregroundStyle(.secondary)
            if !hunting, folder == nil {
                Button { RecordingPickerPresenter.shared.show() } label: { Label("Record", systemImage: "record.circle").font(.system(size: 17, weight: .bold)).padding(.horizontal, 10) }
                    .buttonStyle(.glassProminent).tint(.red).controlSize(.extraLarge).padding(.top, 16)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity).padding(.bottom, 40)
    }
}

private struct Card: View {
    let item: CaptureLibraryItem, home: Home, model: CaptureLibraryModel
    @State private var over = false
    @Environment(\.accessibilityReduceMotion) private var still

    var body: some View {
        let films = home.films[item.id] ?? []
        Button {
            model.searchText = ""
            home.open(item)
        } label: {
            VStack(alignment: .leading, spacing: 12) {
                Color.clear.aspectRatio(16 / 10, contentMode: .fit)
                    .overlay { CaptureLibraryThumbnail(item: item, fills: true) }
                    .overlay { if over, !still, item.isVideo { Glimpse(url: films.first ?? item.fileURL).transition(.opacity) } }
                    .overlay(alignment: .bottomTrailing) {
                        if item.isVideo, item.duration != nil {
                            Text(item.durationText).font(.system(size: 13, weight: .semibold)).monospacedDigit().padding(.horizontal, 10).frame(height: 26)
                                .background(.regularMaterial, in: .capsule).padding(10)
                        }
                    }
                    .clipShape(.rect(cornerRadius: 20)).overlay { RoundedRectangle(cornerRadius: 20).strokeBorder(.white.opacity(0.18)) }
                    .shadow(color: .black.opacity(over ? 0.28 : 0.1), radius: over ? 18 : 6, y: over ? 8 : 2)
                VStack(alignment: .leading, spacing: 2) {
                    Text(item.title).font(.system(size: 19, weight: .bold)).tracking(-0.3).lineLimit(1)
                    Text(item.ago + (films.isEmpty ? "" : films.count == 1 ? ", 1 film" : ", \(films.count) films")).font(.system(size: 14))
                        .foregroundStyle(.secondary)
                }
                .padding(.horizontal, 2)
            }
            .contentShape(.rect)
        }
        .buttonStyle(Press()).onHover { now in withAnimation(.easeOut(duration: 0.18)) { over = now } }
        .draggable(item.id).contextMenu { ItemMenu(item: item, home: home, model: model) }
    }
    private struct Press: ButtonStyle {
        func makeBody(configuration: Configuration) -> some View {
            configuration.label.scaleEffect(configuration.isPressed ? 0.985 : 1).animation(.easeOut(duration: 0.1), value: configuration.isPressed)
        }
    }
}

/// The film plays without sound while the pointer is on it.
private struct Glimpse: NSViewRepresentable {
    let url: URL
    func makeNSView(context: Context) -> FilmLayer {
        let view = FilmLayer()
        let player = AVPlayer(url: url)
        player.isMuted = true
        view.screen.videoGravity = .resizeAspectFill
        view.screen.player = player
        player.play()
        return view
    }
    func updateNSView(_ view: FilmLayer, context: Context) {}
    static func dismantleNSView(_ view: FilmLayer, coordinator: ()) {
        view.screen.player?.pause()
        view.screen.player = nil
    }
}

final class FilmLayer: NSView {
    let screen = AVPlayerLayer()
    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true
        layer?.addSublayer(screen)
    }
    required init?(coder: NSCoder) { nil }
    override func layout() {
        super.layout()
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        screen.frame = bounds
        CATransaction.commit()
    }
    override func hitTest(_ point: NSPoint) -> NSView? { nil }
}
