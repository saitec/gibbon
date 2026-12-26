//  CutCommand.swift
//  The command line, for scripts and tests.

import AppKit

/// `Gibbon --make <recording folder or movie> --type quick --look stage --shape 16:9 --seconds 40 --out film.mp4`
/// The same path the window uses, for scripts and tests.
@MainActor
enum CutCommand {
    static func runIfRequested() -> Bool {
        let a = CommandLine.arguments
        #if DEBUG
            if let at = a.firstIndex(of: "--card-shots"), a.count > at + 2 {
                WindowShots.cards(face: URL(fileURLWithPath: a[at + 1]), into: URL(fileURLWithPath: a[at + 2]))
                return true
            }
            if let at = a.firstIndex(of: "--notch-film"), a.count > at + 1 {
                NotchChecks.film(into: URL(fileURLWithPath: a[at + 1]))
                return true
            }
            if let at = a.firstIndex(of: "--notch-shots"), a.count > at + 1 {
                NotchChecks.shots(into: URL(fileURLWithPath: a[at + 1]), face: a.count > at + 2 ? NSImage(contentsOfFile: a[at + 2]) : nil)
                return true
            }
            if let at = a.firstIndex(of: "--pass-shots"), a.count > at + 1 {
                PassChecks.shots(into: URL(fileURLWithPath: a[at + 1]))
                return true
            }
            if let at = a.firstIndex(of: "--wait-shots"), a.count > at + 1 {
                WindowShots.waits(into: URL(fileURLWithPath: a[at + 1]))
                return true
            }
            if let at = a.firstIndex(of: "--cut-shots"), a.count > at + 2 {
                WindowShots.cuts(URL(fileURLWithPath: a[at + 1]), into: URL(fileURLWithPath: a[at + 2]))
                return true
            }
            if let at = a.firstIndex(where: { ["--home-shots", "--home-live"].contains($0) }), a.count > at + 2 {
                WindowShots.home(demo: URL(fileURLWithPath: a[at + 1]), into: URL(fileURLWithPath: a[at + 2]), live: a[at] == "--home-live")
                return true
            }
        #endif
        #if DEBUG
            if let at = a.firstIndex(of: "--real-camera"), a.count > at + 2 {
                Task { exit(await RealCamera.run(Array(a[(at + 1)...])) ? 0 : 1) }
                return true
            }
            if let at = a.firstIndex(of: "--real-screen"), a.count > at + 1 {
                Task { exit(await RealScreen.run(Array(a[(at + 1)...])) ? 0 : 1) }
                return true
            }
            if let at = a.firstIndex(of: "--again"), a.count > at + 1 {
                // `--again <film.mp4> [--answers folder] [--deliver folder]`: the changes waiting in its review.json, made.
                Task {
                    let film = URL(fileURLWithPath: a[at + 1])
                    let cutter = Cutter(take: Take(session: RecordingSession(directoryURL: film.deletingLastPathComponent().deletingLastPathComponent())))
                    if let i = a.firstIndex(of: "--answers"), a.count > i + 1 { Harness.answers = URL(fileURLWithPath: a[i + 1]) }
                    if let i = a.firstIndex(of: "--engine"), a.count > i + 1, let engine = Engine(rawValue: a[i + 1]) { cutter.engine = engine }
                    do {
                        if let i = a.firstIndex(of: "--deliver"), a.count > i + 1, let last = Review.load(film)?.latest {
                            _ = try await cutter.deliver(film, version: last.n, to: URL(fileURLWithPath: a[i + 1]), title: "Demo")
                        } else { _ = try await cutter.revise(film) }
                        print("done", cutter.note)
                        fflush(stdout)
                        exit(0)
                    } catch {
                        print("failed:", error.localizedDescription)
                        fflush(stdout)
                        exit(1)
                    }
                }
                return true
            }
            if a.contains("--check") {
                Task {
                    let good = await Checks.run()
                    fflush(stdout)
                    exit(good ? 0 : 1)
                }
                return true
            }
            if a.contains("--shell-check") {
                Task {
                    let good = await ShellCheck.run()
                    fflush(stdout)
                    exit(good ? 0 : 1)
                }
                return true
            }
        #endif
        if let at = a.firstIndex(of: "--claude-addon"), a.count > at + 1 {
            do {
                let to = URL(fileURLWithPath: a[at + 1])
                try? FileManager.default.removeItem(at: to)
                try FileManager.default.copyItem(at: Engine.bundle(for: "/Applications/Gibbon.app/Contents/MacOS/Gibbon"), to: to)
                exit(0)
            } catch {
                print("failed:", error.localizedDescription)
                exit(1)
            }
        }
        if let at = a.firstIndex(of: "--learn"), a.count > at + 1 {
            Task {
                do {
                    let made = try await SkillStore.add(URL(fileURLWithPath: a[at + 1]))
                    print("added", made.name, "|", made.line)
                    print(made.guide.prefix(900))
                } catch { print("failed:", error.localizedDescription) }
                fflush(stdout)
                exit(0)
            }
            return true
        }
        guard let at = a.firstIndex(of: "--make"), a.count > at + 1 else { return false }
        func value(_ name: String) -> String? { a.firstIndex(of: "--\(name)").flatMap { a.count > $0 + 1 ? a[$0 + 1] : nil } }
        Task {
            do {
                let given = URL(fileURLWithPath: a[at + 1])
                let session =
                    given.pathExtension == RecordingSession.directoryExtension
                    ? RecordingSession(directoryURL: given) : try TakeImport.session(from: given)
                let cutter = Cutter(take: Take(session: session))
                let began = Date()
                cutter.kind = value("type").flatMap(EditKind.init) ?? .quick
                cutter.style = EditStyle.named(value("style"))
                cutter.clips = value("clips").flatMap(ClipModel.init) ?? .muse
                cutter.skills = SkillStore.all().filter { (value("skill") ?? "").components(separatedBy: ",").contains($0.name) }
                cutter.depth = value("depth").flatMap(Depth.init(rawValue:)) ?? .mix
                cutter.credits = value("credits").flatMap { Int($0) } ?? 40
                if let folder = value("answers") { Harness.answers = URL(fileURLWithPath: folder) }
                cutter.look = value("look")
                cutter.caption = value("captions")
                cutter.bed = value("music").flatMap(Bed.init)
                cutter.shape = value("shape").flatMap(FilmShape.init) ?? .wide
                cutter.seconds = value("seconds").flatMap { Int($0) } ?? 45
                cutter.quickSeconds = value("seconds").flatMap { Int($0) } ?? 0
                cutter.wish = value("wish") ?? ""
                cutter.pixels = a.contains("--4k") ? 3840 : 1920
                cutter.secondLook = !a.contains("--one-look")
                cutter.briefOnly = a.contains("--brief")
                if let plan = value("plan") {
                    cutter.plan = try JSONSerialization.jsonObject(with: Data(contentsOf: URL(fileURLWithPath: plan))) as? [String: Any]
                }
                let teller = Task {
                    var last = ""
                    while !Task.isCancelled {
                        if case .working(let text, _) = cutter.stage, text != last {
                            last = text
                            print(String(format: "%5.0fs %@", Date().timeIntervalSince(began), text))
                            fflush(stdout)
                        }
                        try? await Task.sleep(for: .milliseconds(200))
                    }
                }
                let url = try await cutter.make()
                teller.cancel()
                if let out = value("out") {
                    let to = URL(fileURLWithPath: out)
                    try? FileManager.default.removeItem(at: to)
                    try FileManager.default.copyItem(at: url, to: to)
                }
                print(String(format: "%5.0fs done %@", Date().timeIntervalSince(began), url.path))
                if !cutter.note.isEmpty { print("note:", cutter.note) }
                fflush(stdout)
                exit(0)
            } catch {
                print("failed:", error.localizedDescription)
                fflush(stdout)
                exit(1)
            }
        }
        return true
    }
}

@MainActor
enum TakeImport {
    /// Any movie can be a take. It is copied into the library as its own recording.
    static func session(from movie: URL) throws -> RecordingSession {
        let session = try RecordingSessionStore.createSession()
        try FileManager.default.copyItem(at: movie, to: session.screenURL)
        return session
    }
}
