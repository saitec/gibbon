//  WindowShots.swift
//  Debug only: draws every state of the tiny window to a picture, for checking by eye.

#if DEBUG
    import SwiftUI

    @MainActor
    enum WindowShots {
        static func take(session: RecordingSession, into folder: URL) {
            let film =
                (try? FileManager.default.contentsOfDirectory(at: Take(session: session).workFolder, includingPropertiesForKeys: nil))?.first {
                    $0.pathExtension == "mp4" && $0.lastPathComponent != "picture.mp4"
                } ?? session.screenURL
            let states: [(String, Cutter.Stage, EditKind, StylePicker.Shelf)] = [
                ("1-quick", .choosing, .quick, .looks), ("2-agentic", .choosing, .agentic, .talking),
                ("3-immersive", .choosing, .immersive, .channels), ("4-skills", .choosing, .agentic, .skills),
                ("5-working", .working("Claude is drawing 6 new scenes", 0.42), .agentic, .looks),
                ("5b-over", .working("Claude is choosing the story", nil), .agentic, .looks), ("6-done", .done(film), .quick, .looks),
                ("7-sign-in", .needsSignIn(.claudeApp), .agentic, .looks), ("8-waiting", .signingIn(.claudeApp), .agentic, .looks),
                ("9-sloosh", .needsSloosh(.claude), .immersive, .looks),
                ("10-failed", .failed("I could not hear enough speech in this take."), .quick, .looks),
            ]
            Task {
                for (dark, name) in [(false, "light"), (true, "dark")] {
                    for (title, stage, kind, shelf) in states {
                        let cutter = Cutter(take: Take(session: session))
                        cutter.kind = kind
                        cutter.look = kind == .quick ? "pop" : nil
                        if title == "2-agentic" { cutter.style = EditStyle.named("cutout-proof") }
                        if title == "3-immersive" { cutter.style = EditStyle.named("vox") }
                        let early =
                            title == "5-working"
                            ? ["pop", "field", "grid", "stage", "press"].compactMap { id in
                                Bundle.main.url(forResource: id, withExtension: "webp", subdirectory: "Previews/looks").flatMap {
                                    CGImageSourceCreateWithURL($0 as CFURL, nil)
                                }.flatMap { CGImageSourceCreateImageAtIndex($0, 0, nil) }.map { Cutter.Draft(id: id, picture: $0.small(420)) }
                            } : []
                        cutter.engine = title == "9-sloosh" ? .claude : .claudeApp
                        cutter.waitsForChat = title == "5b-over"
                        cutter.pose(stage, drafts: early, sent: early.isEmpty ? [] : ["your words", "12 stills", "the Vox style"])
                        let view = NSHostingView(
                            rootView: TinyView(cutter: cutter, close: {}, shelf: shelf).background(Color(nsColor: .windowBackgroundColor)))
                        let window = NSWindow(
                            contentRect: CGRect(origin: CGPoint(x: -9000, y: -9000), size: view.fittingSize), styleMask: .borderless,
                            backing: .buffered, defer: false)
                        window.appearance = NSAppearance(named: dark ? .darkAqua : .aqua)
                        window.isReleasedWhenClosed = false
                        window.contentView = view
                        window.orderBack(nil)
                        try? await Task.sleep(for: .milliseconds(title == "6-done" ? 1500 : 600))
                        window.setContentSize(view.fittingSize)
                        view.layoutSubtreeIfNeeded()
                        try? await Task.sleep(for: .milliseconds(150))
                        if let bitmap = view.bitmapImageRepForCachingDisplay(in: view.bounds) {
                            view.cacheDisplay(in: view.bounds, to: bitmap)
                            try? bitmap.representation(using: .png, properties: [:])?.write(to: folder.appendingPathComponent("\(name)-\(title).png"))
                        }
                        window.close()
                    }
                }
                exit(0)
            }
        }
    }
#endif
