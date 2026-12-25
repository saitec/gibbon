//  WindowShots.swift
//  Debug only: draws every state of the tiny window to a picture, for checking by eye.

#if DEBUG
    import AVFoundation
    import SwiftUI
    import WebKit

    @MainActor
    enum WindowShots {
        /// The recorder card in every state, over a plain ground.
        static func cards(face: URL, into folder: URL) {
            let me = NSImage(contentsOf: face)
            let all: [(String, RecorderPose)] = [
                ("1-ready", .init()), ("2-camera", .init(face: me)), ("3-me", .init(face: me, source: .me)), ("4-waking", .init(state: .waking, source: .me)),
                ("5-recording-me", .init(state: .recording, face: me, source: .me)), ("6-recording", .init(state: .recording)), ("7-paused", .init(state: .paused)),
            ]
            Task {
                for (dark, look) in [(false, "light"), (true, "dark")] {
                    let window = NSWindow(contentRect: CGRect(x: -9000, y: -9000, width: 340 * all.count + 20, height: 520), styleMask: .borderless, backing: .buffered, defer: false)
                    window.appearance = NSAppearance(named: dark ? .darkAqua : .aqua)
                    window.isReleasedWhenClosed = false
                    let row = HStack(alignment: .bottom, spacing: 20) {
                        ForEach(all, id: \.0) { _, pose in RecorderCard(pose: pose).glassEffect(.regular, in: .rect(cornerRadius: 30)) }
                    }.padding(20).frame(maxWidth: .infinity, maxHeight: .infinity).background(Color(nsColor: dark ? NSColor(white: 0.16, alpha: 1) : NSColor(white: 0.82, alpha: 1)))
                    window.contentView = NSHostingView(rootView: row)
                    window.orderBack(nil)
                    try? await Task.sleep(for: .milliseconds(900))
                    if let view = window.contentView, let bitmap = view.bitmapImageRepForCachingDisplay(in: view.bounds) {
                        view.cacheDisplay(in: view.bounds, to: bitmap)
                        try? bitmap.representation(using: .png, properties: [:])?.write(to: folder.appendingPathComponent("card-\(look).png"))
                    }
                    window.close()
                }
                exit(0)
            }
        }
        /// The cuts page by itself. `film` is a finished film in a sample take. The whole window's glass only shows on a real screen, see --home-live.
        static func cuts(_ film: URL, into folder: URL) {
            let session = RecordingSession(directoryURL: film.deletingLastPathComponent().deletingLastPathComponent())
            let item = CaptureLibraryItem(
                id: Home.id(session), historyIDs: [], name: "Why gibbons never miss", fileURL: session.screenURL, session: session, createdAt: Date().addingTimeInterval(-900), modifiedAt: Date(),
                pixelWidth: 1920, pixelHeight: 1080, duration: 34, isVideo: true, hasEdits: false, hasDraft: false, cloudURL: nil, source: nil, thumbnailKey: "cuts")
            let home = Home.shared
            home.pose([item], folders: [])
            home.open(item, film: film)
            let all = [("1-cut", "cut c2", 970, 820), ("2-write", "write c1", 970, 820), ("3-new", "new", 970, 820), ("4-compare", "compare", 970, 820), ("5-whole", "cut c3", 970, 1900), ("6-small", "cut c2", 600, 640)]
            Task {
                for (name, act, w, h) in all {
                    for dark in [false, true] {
                        let window = NSWindow(contentRect: CGRect(x: -9000, y: -9000, width: w, height: h), styleMask: .borderless, backing: .buffered, defer: false)
                        window.appearance = NSAppearance(named: dark ? .darkAqua : .aqua)
                        window.isReleasedWhenClosed = false
                        window.contentView = NSHostingView(rootView: ReviewPage(item: item, home: home, film: film).background(Color(nsColor: .windowBackgroundColor)))
                        window.orderBack(nil)
                        try? await Task.sleep(for: .milliseconds(500))
                        home.act("")
                        try? await Task.sleep(for: .milliseconds(50))
                        home.act(act)
                        try? await Task.sleep(for: .milliseconds(1100))
                        if let view = window.contentView, let map = view.bitmapImageRepForCachingDisplay(in: view.bounds) {
                            view.cacheDisplay(in: view.bounds, to: map)
                            try? map.representation(using: .png, properties: [:])?.write(to: folder.appendingPathComponent("\(name)-\(dark ? "dark" : "light").png"))
                        }
                        window.close()
                    }
                }
                exit(0)
            }
        }
        /// The waiting scene in the Mac's own WebKit, every act by night and by day, and how long one frame takes.
        static func waits(into folder: URL) {
            let page = WaitPage(), web = page.open(cold: ProcessInfo.processInfo.environment["COLD"].flatMap(Int.init)), shape = (ProcessInfo.processInfo.environment["SIZE"] ?? "1000x780").split(separator: "x").compactMap { Double($0) }, size = CGSize(width: shape[0], height: shape[1])
            let window = NSWindow(contentRect: CGRect(origin: CGPoint(x: -9000, y: -9000), size: size), styleMask: .borderless, backing: .buffered, defer: false)
            window.isReleasedWhenClosed = false
            window.contentView = web
            window.orderBack(nil)
            let drafts = ["pop", "field", "grid", "stage", "press"].compactMap { id in
                Bundle.main.url(forResource: id, withExtension: "webp", subdirectory: "Previews/looks").flatMap { CGImageSourceCreateWithURL($0 as CFURL, nil) }
                    .flatMap { CGImageSourceCreateImageAtIndex($0, 0, nil) }.map { Cutter.Draft(id: id, picture: $0.small(420)) }
            }
            let began = Date()
            Task {
                while !page.ready, -began.timeIntervalSinceNow < 30 { try? await Task.sleep(for: .milliseconds(50)) }
                print(page.ready ? "ready in \(String(format: "%.2f", -began.timeIntervalSinceNow)) s" : "it never opened")
                if let cost = try? await web.callAsyncJavaScript("return JSON.stringify(WAIT.cost())", arguments: [:], in: nil, contentWorld: .page) { print(cost) }
                if ProcessInfo.processInfo.environment["COLD"] != nil { exit(0) }
                // LOAD=seconds plays the print act at its real pace, to see what it costs a film made at the same time.
                if let load = ProcessInfo.processInfo.environment["LOAD"].flatMap(Double.init) {
                    page.show(act: .print, value: 0.5, drafts: drafts, spot: CGRect(x: 0, y: 0, width: size.width, height: size.height - 330), night: true, still: false)
                    var spent = 0.0, count = 0.0
                    while -began.timeIntervalSinceNow < load {
                        let ms = try? await web.callAsyncJavaScript("const a = performance.now(); WAIT.draw(a / 1000, .1, 3); WAIT.E.r.getContext().finish(); return performance.now() - a", arguments: [:], in: nil, contentWorld: .page) as? Double
                        spent += ms ?? 0; count += 1
                        try? await Task.sleep(for: .milliseconds(max(1, 100 - Int(ms ?? 0))))
                    }
                    print("\(Int(count)) frames, \(String(format: "%.1f", spent / max(1, count))) ms each")
                    exit(0)
                }
                for night in [true, false] {
                    for act in WaitAct.allCases {
                        page.show(act: act, value: 0.55, drafts: drafts, spot: CGRect(x: 0, y: 0, width: size.width, height: size.height - 330), night: night, still: false)
                        try? await Task.sleep(for: .milliseconds(250))
                        do {
                            let said = try await web.callAsyncJavaScript("""
                                for (let i = 0; i < 30; i++) WAIT.settle(i / 12, 1 / 12);
                                const px = new Uint8Array(4), gl = WAIT.E.r.getContext(), a = performance.now(); let t = 2.5;
                                for (let i = 0; i < 10; i++) { WAIT.draw(t += 1 / 12, 1 / 12, 4); gl.readPixels(0, 0, 1, 1, gl.RGBA, gl.UNSIGNED_BYTE, px); }
                                return ((performance.now() - a) / 10).toFixed(1) + ' ms a frame at ' + WAIT.E.w + ' x ' + WAIT.E.h;
                                """, arguments: [:], in: nil, contentWorld: .page)
                            print(act.rawValue, night ? "night" : "day", said ?? "")
                            let picture = try await web.takeSnapshot(configuration: nil)
                            if let tiff = picture.tiffRepresentation { try NSBitmapImageRep(data: tiff)?.representation(using: .jpeg, properties: [.compressionFactor: 0.9])?.write(to: folder.appendingPathComponent("\(act.rawValue)-\(night ? "night" : "day").jpg")) }
                        } catch { print(act.rawValue, error) }
                    }
                }
                exit(0)
            }
        }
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
            let reviewed = Home.films(of: take.session!).first { Review.load($0) != nil }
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
                ("7-cut", { home.open(take, film: reviewed); home.act("cut c2") }), ("7-write", { home.act("write c1") }), ("7-new", { home.act("new") }), ("7-compare", { home.act("compare") }),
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
