//  WindowShots.swift
//  Debug only: draws every state of the tiny window to a picture, for checking by eye.

#if DEBUG
    import AVFoundation
    import SwiftUI

    @MainActor
    enum WindowShots {
        /// The big window, with sample recordings only. `demo` is the repo folder.
        static func home(demo: URL, into folder: URL, live: Bool = false) {
            func sample(_ name: String, _ path: String, _ days: Double, session: Bool = false) -> CaptureLibraryItem {
                let url = demo.appendingPathComponent(path)
                let take = session ? RecordingSession(directoryURL: url) : nil
                let file = take?.screenURL ?? url
                let length = CMTimeGetSeconds(AVURLAsset(url: file).duration)
                return CaptureLibraryItem(
                    id: take.map(Home.id) ?? path, historyIDs: [], name: name, fileURL: file, session: take,
                    createdAt: Date().addingTimeInterval(-days * 86400 - 900), modifiedAt: Date(), pixelWidth: 1920, pixelHeight: 1080,
                    duration: length, isVideo: true, hasEdits: false, hasDraft: false, cloudURL: nil, source: nil, thumbnailKey: path)
            }
            let take = sample("Why gibbons never miss", "test/fixture/Demo.gibbonrec", 0, session: true)
            let more = [
                sample("Bug: the menu jumps", "docs/films/quick.mp4", 0.2), sample("Hello from the forest", "docs/films/agentic.mp4", 1),
                sample("Week 51 update", "docs/films/immersive.mp4", 1.2), sample("How the new key works", "samples/recut-field-notes.mp4", 4),
            ]
            let home = Home.shared
            @discardableResult func make(_ stage: Cutter.Stage, _ kind: EditKind? = nil, drafts: Bool = false) -> Cutter {
                home.open(take, film: nil)
                let cutter = TinyWindow.shared.pose(take.session!)
                if let kind { cutter.pick(kind) }
                cutter.engine = .claudeApp
                let early = !drafts ? [] : ["pop", "field", "grid", "stage", "press"].compactMap { id in
                    Bundle.main.url(forResource: id, withExtension: "webp", subdirectory: "Previews/looks").flatMap { CGImageSourceCreateWithURL($0 as CFURL, nil) }
                        .flatMap { CGImageSourceCreateImageAtIndex($0, 0, nil) }.map { Cutter.Draft(id: id, picture: $0.small(420)) }
                }
                cutter.pose(stage, picked: kind != nil, drafts: early, sent: early.isEmpty ? [] : ["your words", "12 stills", "the Vox style"])
                home.making = true
                return cutter
            }
            let states: [(String, () -> Void)] = [
                ("1-everything", { home.place = .everything }), ("2-folder", { home.place = .folder(home.folders[0].id) }),
                ("3-watch", { home.open(take, film: nil) }), ("4-recording", { home.watch(nil) }),
                ("5-choose", { make(.choosing) }), ("5-quick", { make(.choosing, .quick) }), ("5-motion", { make(.choosing, .agentic) }),
                ("5-immersive", { make(.choosing, .immersive) }), ("5-wait", { make(.working("Claude is drawing 6 new scenes", 0.42), .agentic, drafts: true) }),
                ("5-chat", { make(.working("Claude is choosing the story", nil), .agentic).waitsForChat = true }),
                ("5-sign-in", { make(.needsSignIn(.claudeApp), .agentic) }), ("5-sloosh", { make(.needsSloosh(.claude), .immersive) }),
                ("5-failed", { make(.failed("I could not hear enough speech in this take."), .quick) }),
                ("6-empty", { home.making = false; home.pose([], folders: []); home.place = .everything }),
            ]
            Task {
                for (dark, name) in [(false, "light"), (true, "dark")] {
                    if live, dark { break }
                    home.pose([take] + more, folders: [.init(name: "For the team", items: [more[2].id, more[0].id]), .init(name: "Demos", items: [more[3].id])])
                    let window = NSWindow(
                        contentRect: CGRect(x: live ? 120 : -9000, y: live ? 90 : -9000, width: 1240, height: 820),
                        styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView], backing: .buffered, defer: false)
                    window.titlebarAppearsTransparent = true
                    window.titleVisibility = .hidden
                    window.appearance = NSAppearance(named: dark ? .darkAqua : .aqua)
                    window.isReleasedWhenClosed = false
                    window.contentView = NSHostingView(rootView: HomeWindow())
                    if live {
                        window.toolbarStyle = .unified
                        window.orderBack(nil)
                        // `echo 3-watch dark > <folder>/go` moves it on.
                        while true {
                            if let said = try? String(contentsOf: folder.appendingPathComponent("go"), encoding: .utf8) {
                                try? FileManager.default.removeItem(at: folder.appendingPathComponent("go"))
                                let words = said.split(whereSeparator: \.isWhitespace).map(String.init)
                                if let next = states.first(where: { $0.0 == words.first }) { next.1() }
                                window.appearance = NSAppearance(named: words.contains("dark") ? .darkAqua : .aqua)
                                window.setContentSize(words.contains("small") ? NSSize(width: 860, height: 640) : NSSize(width: 1240, height: 820))
                            }
                            try? await Task.sleep(for: .milliseconds(200))
                        }
                    }
                    window.orderBack(nil)
                    for (title, set) in states {
                        set()
                        try? await Task.sleep(for: .milliseconds(1300))
                        guard let view = window.contentView?.superview, let bitmap = view.bitmapImageRepForCachingDisplay(in: view.bounds) else { continue }
                        view.cacheDisplay(in: view.bounds, to: bitmap)
                        try? bitmap.representation(using: .png, properties: [:])?.write(to: folder.appendingPathComponent("\(name)-\(title).png"))
                    }
                    window.close()
                }
                exit(0)
            }
        }
    }
#endif
