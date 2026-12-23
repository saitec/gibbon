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
                if item.isVideo { WatchPage(item: item, home: home).id(id) } else { PicturePage(item: item, home: home).id(id) }
            } else {
                VStack(spacing: 12) {
                    ProgressView()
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

private struct Pane: View {
    let home: Home
    @Bindable var model: CaptureLibraryModel
    @State private var naming: UUID?
    @State private var shut: Set<UUID> = []

    enum Spot: Hashable {
        case everything, folder(UUID), item(String), film(String, URL?)
    }
    private var spot: Binding<Spot?> {
        Binding {
            switch home.place {
            case .everything: .everything
            case .folder(let id): .folder(id)
            case .item(let id): home.films[id]?.isEmpty == false ? .film(id, home.film) : .item(id)
            }
        } set: { now in
            model.searchText = ""
            switch now {
            case .everything: home.place = .everything
            case .folder(let id): home.place = .folder(id)
            case .item(let id): if let item = home.item(id) { home.open(item) }
            case .film(let id, let film):
                home.place = .item(id)
                home.watch(film)
            case nil: break
            }
        }
    }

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
            Label("Everything", systemImage: "square.grid.2x2").font(.system(size: 15, weight: .semibold)).tag(Spot.everything)
                .dropDestination(for: String.self) { ids, _ in
                    ids.forEach { home.put($0, in: nil) }
                    return true
                }
            Section {
                ForEach(home.folders) { folder in
                    DisclosureGroup(
                        isExpanded: Binding(get: { !shut.contains(folder.id) }, set: { if $0 { shut.remove(folder.id) } else { shut.insert(folder.id) } })
                    ) {
                        ForEach(home.things(in: folder)) { rows($0) }
                    } label: {
                        FolderName(folder: folder, home: home, naming: $naming)
                    }
                    .tag(Spot.folder(folder.id))
                }
            } header: {
                HStack {
                    Text("Folders")
                    Spacer()
                    Button("Make a folder", systemImage: "plus") { naming = home.addFolder().id }.labelStyle(.iconOnly).buttonStyle(.borderless).help(
                        "Make a folder")
                }
                .dropDestination(for: String.self) { ids, _ in
                    guard let first = ids.first else { return false }
                    naming = home.addFolder(holding: first).id
                    return true
                }
            }
            ForEach(days, id: \.0) { day, items in Section(day) { ForEach(items) { rows($0) } } }
        }
        .listStyle(.sidebar).environment(\.defaultMinListRowHeight, 34)
        .searchable(text: $model.searchText, placement: .sidebar, prompt: "Find anything you said")
        .safeAreaBar(edge: .bottom) { RecordButtons().padding(12) }
    }

    /// A recording works like a folder too: its films hang under it while you are there.
    @ViewBuilder private func rows(_ item: CaptureLibraryItem) -> some View {
        let films = home.films[item.id] ?? []
        HStack(spacing: 9) {
            CaptureLibraryThumbnail(item: item, fills: true).frame(width: 32, height: 22).clipShape(.rect(cornerRadius: 5))
            Text(item.title).font(.system(size: 14)).lineLimit(1)
            Spacer(minLength: 0)
            if working(item) { ProgressView().controlSize(.mini) }
        }
        .badge(home.place == .item(item.id) ? 0 : films.count).tag(Spot.item(item.id)).draggable(item.id)
        .contextMenu { ItemMenu(item: item, home: home, model: model) }
        if home.place == .item(item.id), !films.isEmpty {
            Label("Recording", systemImage: "record.circle").font(.system(size: 13)).padding(.leading, 26).tag(Spot.film(item.id, nil))
            ForEach(films, id: \.self) { film in
                Label(filmName(film), systemImage: "film").font(.system(size: 13)).padding(.leading, 26).tag(Spot.film(item.id, film))
            }
        }
    }
    private func working(_ item: CaptureLibraryItem) -> Bool {
        guard let cutter = TinyWindow.shared.cutter, Home.id(cutter.take.session) == item.id, case .working = cutter.stage else { return false }
        return true
    }
}

private struct FolderName: View {
    let folder: Home.Folder, home: Home
    @Binding var naming: UUID?
    @State private var name = ""
    @State private var over = false
    @FocusState private var typing: Bool
    var body: some View {
        Label {
            if naming == folder.id {
                TextField("Name", text: $name).focused($typing).onSubmit(finish).onExitCommand { naming = nil }
                    .onAppear {
                        name = folder.name
                        typing = true
                    }
                    .onChange(of: typing) { _, now in if !now { finish() } }
            } else {
                Text(folder.name).fontWeight(.medium)
            }
        } icon: {
            Image(systemName: over ? "folder.fill" : "folder")
        }
        .font(.system(size: 14)).frame(maxWidth: .infinity, alignment: .leading).contentShape(.rect)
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
        Button("Edit by hand") { edit(item) }
        Button("Show in Finder") { NSWorkspace.shared.activateFileViewerSelecting([item.ownedURL]) }
        Divider()
        Button("Move to Trash", role: .destructive) { model.pendingTrash = [item] }
    }
    private func edit(_ item: CaptureLibraryItem) {
        if item.isVideo { CaptureShelfPresenter.shared.onEditVideo?(item.ownedURL) } else { CaptureShelfPresenter.shared.onAnnotate?(item.fileURL) }
    }
}

/// One big button. It turns into Stop, with the time, while a take is running.
private struct RecordButtons: View {
    @State private var recorder = ScreenRecordingManager.shared
    @State private var camera = CameraTake.shared
    private var busy: Bool { recorder.isActive || camera.isRunning }
    var body: some View {
        GlassEffectContainer(spacing: 8) {
            HStack(spacing: 8) {
                Button { OneKey.screen() } label: {
                    HStack(spacing: 8) {
                        Image(systemName: busy ? "stop.fill" : "record.circle")
                        if busy {
                            TimelineView(.periodic(from: .now, by: 1)) { _ in
                                Text("Stop  \(clock(camera.isRunning ? Date().timeIntervalSince(camera.began) : recorder.elapsedTime))").monospacedDigit()
                            }
                        } else {
                            Text("Record")
                        }
                    }
                    .font(.system(size: 16, weight: .bold)).frame(maxWidth: .infinity)
                }
                .buttonStyle(.glassProminent).tint(.red).help("Record the screen, or stop")
                if !busy {
                    Button("Record the camera", systemImage: "video.fill") { OneKey.camera() }.buttonStyle(.glass).buttonBorderShape(.circle)
                        .labelStyle(.iconOnly).help("Record just the camera")
                    Button("Take a screenshot", systemImage: "viewfinder") { CaptureCoordinator.shared.captureArea() }.buttonStyle(.glass)
                        .buttonBorderShape(.circle).labelStyle(.iconOnly).help("Take a screenshot")
                }
            }
        }
        .controlSize(.extraLarge)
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
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 300, maximum: 560), spacing: 24, alignment: .top)], spacing: 32) {
                            ForEach(shown) { item in Card(item: item, home: home, model: model) }
                        }
                    }
                    .padding(.horizontal, 32).padding(.top, 4).padding(.bottom, 40)
                }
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
                Button { OneKey.screen() } label: { Label("Record", systemImage: "record.circle").font(.system(size: 17, weight: .bold)).padding(.horizontal, 10) }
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
