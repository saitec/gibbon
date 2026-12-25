//  Home.swift
//  What the window is showing, and the folders. Folders only group things: the files never move.

import AppKit
import Observation

@MainActor @Observable
final class Home {
    static let shared = Home()

    enum Place: Hashable {
        case everything
        case folder(UUID)
        case item(String)
    }
    struct Folder: Codable, Identifiable, Equatable {
        var id = UUID()
        var name: String
        var items: [String] = []
    }
    private struct Saved: Codable {
        var folders: [Folder] = []
        var links: [String: String] = [:]
    }

    var place = Place.everything { didSet { if place != oldValue { arrive() } } }
    /// The film being watched. Nothing means the recording itself.
    private(set) var film: URL? { didSet { if let film, reviews[film] == nil { reload(film) } } }
    /// The "make a film" card is lying on the page.
    var making = false
    private(set) var films: [String: [URL]] = [:]
    private var saved = Saved()
    /// Debug pictures use samples, so nobody's real recordings end up in the docs.
    @ObservationIgnored var posed: [CaptureLibraryItem]?

    private let file = Brand.folder.appendingPathComponent("folders.json")

    private init() { if let data = try? Data(contentsOf: file), let made = try? JSONDecoder().decode(Saved.self, from: data) { saved = made } }

    // MARK: Things

    var items: [CaptureLibraryItem] { posed ?? CaptureLibraryModel.shared.items }
    var found: [CaptureLibraryItem] { posed ?? CaptureLibraryModel.shared.visibleItems }
    func item(_ id: String) -> CaptureLibraryItem? { items.first { $0.id == id } }
    var current: CaptureLibraryItem? { if case .item(let id) = place { item(id) } else { nil } }

    static func id(_ session: RecordingSession) -> String { "recording:\(session.directoryURL.standardizedFileURL.path)" }

    /// Finished films lie beside their take. Newest first.
    func recount() {
        var now: [String: [URL]] = [:]
        for item in items { if let session = item.session { now[item.id] = Self.films(of: session) } }
        if now != films { films = now }
        if let film, !FileManager.default.fileExists(atPath: film.path) { self.film = nil }
    }
    static func films(of session: RecordingSession) -> [URL] {
        let files =
            (try? FileManager.default.contentsOfDirectory(
                at: Take(session: session).workFolder, includingPropertiesForKeys: [.contentModificationDateKey])) ?? []
        func made(_ url: URL) -> Date { (try? url.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate) ?? .distantPast }
        return files.filter { $0.pathExtension == "mp4" && $0.lastPathComponent != "picture.mp4" }.sorted { made($0) > made($1) }
    }

    // MARK: Going places

    func open(_ item: CaptureLibraryItem, film: URL? = nil) {
        place = .item(item.id)
        self.film = film ?? films[item.id]?.first
    }
    func watch(_ film: URL?) { self.film = film }

    // MARK: Cuts

    /// What was said about each film that has been opened. The files are the truth; this only saves reading them over and over.
    private var reviews: [URL: Review] = [:]
    func review(_ film: URL) -> Review? { reviews[film] }
    func reload(_ film: URL) { reviews[film] = Review.load(film) }
    func change(_ film: URL, _ edit: (inout Review) -> Void) {
        guard var review = reviews[film] else { return }
        edit(&review)
        reviews[film] = review
        do { try review.save(film) } catch { NSLog("Gibbon could not save the notes: \(error.localizedDescription)") }
    }
    /// From outside the window: a take just ended, or a film is ready.
    func open(_ session: RecordingSession, film: URL? = nil, making: Bool = false, quietly: Bool = false) {
        place = .item(Self.id(session))
        films[Self.id(session)] = Self.films(of: session)
        self.film = film ?? (making ? nil : films[Self.id(session)]?.first)
        self.making = making
        let library = CaptureLibraryModel.shared
        library.searchText = ""
        library.refresh()
        if quietly, let open = library.openWindow { open() } else { library.show() }
    }
    private func arrive() {
        making = false
        film = nil
    }

    // MARK: Folders

    var folders: [Folder] { saved.folders }
    func folder(_ id: UUID) -> Folder? { saved.folders.first { $0.id == id } }
    func folder(holding item: String) -> Folder? { saved.folders.first { $0.items.contains(item) } }
    func things(in folder: Folder) -> [CaptureLibraryItem] { items.filter { folder.items.contains($0.id) } }

    @discardableResult func addFolder(holding item: String? = nil) -> Folder {
        let names = Set(saved.folders.map(\.name))
        var name = "New folder"
        var n = 2
        while names.contains(name) {
            name = "New folder \(n)"
            n += 1
        }
        let made = Folder(name: name)
        saved.folders.append(made)
        if let item { put(item, in: made.id) } else { keep() }
        return made
    }
    func rename(_ id: UUID, to name: String) {
        let name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty, let at = saved.folders.firstIndex(where: { $0.id == id }) else { return }
        saved.folders[at].name = name
        keep()
    }
    /// What was inside stays in Everything.
    func removeFolder(_ id: UUID) {
        saved.folders.removeAll { $0.id == id }
        if place == .folder(id) { place = .everything }
        keep()
    }
    func put(_ item: String, in folder: UUID?) {
        for at in saved.folders.indices { saved.folders[at].items.removeAll { $0 == item } }
        if let at = saved.folders.firstIndex(where: { $0.id == folder }) { saved.folders[at].items.append(item) }
        keep()
    }

    // MARK: Links

    /// A link belongs to one version of one file. Change the file and the old link no longer counts.
    private func key(_ file: URL) -> String {
        let changed = (try? FileManager.default.attributesOfItem(atPath: file.path)[.modificationDate] as? Date) ?? .distantPast
        return "\(file.path)#\(Int(changed.timeIntervalSince1970))"
    }
    func link(for file: URL) -> String? { saved.links[key(file)] }
    func remember(_ link: String, for file: URL) {
        saved.links[key(file)] = link
        keep()
    }

    /// How a file gets online: the person's own storage. Checks replace it.
    @ObservationIgnored var canLink = { CloudUploader.shared.isConfigured }
    @ObservationIgnored var send: (URL, String) async throws -> String = { file, title in
        try await CloudUploader.shared.upload(itemID: UUID(), fileURL: file, title: title).url
    }
    private(set) var linking: Set<URL> = []
    /// The link for this version of the file, made once.
    func makeLink(for file: URL, title: String) async throws -> String {
        if let made = link(for: file) { return made }
        guard linking.insert(file).inserted else { throw CutError("That link is already on its way.") }
        defer { linking.remove(file) }
        // Sent from its own folder, so the uploader ships this file and not the raw recording beside it.
        let made = try await send(try Self.named(file, title), title)
        remember(made, for: file)
        return made
    }
    /// A copy with a name people can read, because chats show the file name.
    static func named(_ file: URL, _ title: String) throws -> URL {
        let folder = Brand.temporary("share")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let to = folder.appendingPathComponent(fileName(file, title))
        try FileManager.default.copyItem(at: file, to: to)
        return to
    }
    static func fileName(_ file: URL, _ title: String) -> String {
        var clean = title.components(separatedBy: CharacterSet(charactersIn: "/:\\\n")).joined(separator: ".").trimmingCharacters(in: .whitespaces)
        while clean.hasPrefix(".") { clean.removeFirst() }
        return "\(clean.isEmpty ? Brand.name : String(clean.prefix(120))).\(file.pathExtension)"
    }

    private func keep() {
        guard posed == nil else { return }
        do {
            let writer = JSONEncoder()
            writer.outputFormatting = [.prettyPrinted, .sortedKeys]
            // The very first folder on a new Mac comes before anything else was saved here.
            try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
            try writer.encode(saved).write(to: file, options: .atomic)
        } catch { NSLog("Gibbon could not save the folders: \(error.localizedDescription)") }
    }

    #if DEBUG
        /// What a posed picture should show on the cuts page.
        private(set) var act = ""
        func act(_ now: String) { act = now }
        func pose(_ items: [CaptureLibraryItem], folders: [Folder]) {
            posed = items
            saved = Saved(folders: folders)
            recount()
        }
    #endif
}

extension CaptureLibraryItem {
    /// Files are called things like Gibbon_2026-12-23-03-08. People are not that strange, so say when it was instead.
    var title: String {
        if !name.hasPrefix("Gibbon_"), !name.hasPrefix("Gibbon 20"), !name.isEmpty { return name }
        let time = createdAt.formatted(date: .omitted, time: .shortened)
        let day = createdAt.formatted(.dateTime.weekday(.wide))
        let hour = Calendar.current.component(.hour, from: createdAt)
        let part = hour < 5 ? "late night" : hour < 12 ? "morning" : hour < 17 ? "afternoon" : hour < 21 ? "evening" : "night"
        return isVideo ? "\(day) \(part), \(time)" : "Screenshot, \(day) \(time)"
    }
    var ago: String {
        Date().timeIntervalSince(createdAt) < 60 ? "just now" : createdAt.formatted(.relative(presentation: .named, unitsStyle: .wide))
    }
    var length: String {
        guard let duration, duration.isFinite else { return "" }
        let seconds = Int(duration.rounded())
        return seconds < 60 ? "\(seconds) sec" : "\(seconds / 60) min" + (seconds % 60 == 0 || seconds > 600 ? "" : " \(seconds % 60)")
    }
}

/// `agentic-pop-tall.mp4` is "Pop, tall" to a person.
func filmName(_ url: URL) -> String {
    var parts = url.deletingPathExtension().lastPathComponent.split(separator: "-").map(String.init)
    if let first = parts.first, EditKind(rawValue: first) != nil { parts.removeFirst() }
    let sharp = parts.last == "4k"
    if sharp { parts.removeLast() }
    let shape = parts.count > 1 ? parts.removeLast() : ""
    let look = parts.joined(separator: " ").capitalized
    return look + (shape.isEmpty || shape == "wide" ? "" : ", \(shape)") + (sharp ? ", 4K" : "")
}
