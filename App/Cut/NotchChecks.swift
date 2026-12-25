//  NotchChecks.swift
//  Debug only. Every kind of Mac, tried on this one.

#if DEBUG
    import AppKit
    import SwiftUI

    @MainActor enum NotchChecks {
        private static let book = CGRect(x: 0, y: 0, width: 1512, height: 982)
        private static func crown(_ model: String, _ frame: CGRect, builtIn: Bool = true, safe: CGFloat = 0, gap: CGFloat? = nil, bar: CGFloat = 24) -> Crown {
            let left = gap.map { CGRect(x: frame.minX, y: frame.maxY - max(safe, 32), width: (frame.width - $0) / 2, height: max(safe, 32)) }
            let right = gap.map { CGRect(x: frame.midX + $0 / 2, y: frame.maxY - max(safe, 32), width: (frame.width - $0) / 2, height: max(safe, 32)) }
            return Crown.of(model: model, builtIn: builtIn, frame: frame, safeTop: safe, left: left, right: right, bar: bar)
        }
        static let macs: [(String, Crown)] = [
            ("notch", crown("Mac15,6", book, safe: 32, gap: 185, bar: 33)), ("island", crown("Mac17,11", book, safe: 38, gap: 140, bar: 38)), ("none", crown("Mac16,11", CGRect(x: 0, y: 0, width: 1920, height: 1080), builtIn: false, bar: 30)),
        ]

        static let all: [(String, () async throws -> Bool)] = [
            ("a MacBook with a notch is a notch, exactly as wide as the hole", { let c = macs[0].1; return c.kind == .notch && c.size == CGSize(width: 185, height: 32) && c.drop == 0 && c.middle == 756 }),
            ("the four PROLED MacBook Pros have the island", { Crown.islands.allSatisfy { crown($0, book, safe: 38, gap: 140, bar: 38).kind == .island } }),
            ("an island Mac that tells us nothing still gets covered in the middle", { let c = crown("Mac17,12", book, bar: 0); return c.kind == .island && c.size.width == 150 && c.size.height > 20 && c.middle == 756 }),
            ("a screen beside an island Mac has none", { crown("Mac17,12", book, builtIn: false).kind == .none }),
            ("a screen beside a notched MacBook has none, wherever it sits", { let c = crown("Mac15,6", CGRect(x: -1920, y: 300, width: 1920, height: 1080), builtIn: false); return c.kind == .none && c.middle == -960 }),
            ("a Mac nobody has seen yet goes by its hole, not its name", { crown("Mac99,1", book, safe: 32, gap: 200).kind == .notch && crown("Mac99,1", book).kind == .none }),
            ("a notch hidden by a lower resolution is no notch", { crown("Mac15,6", book, safe: 0, gap: nil).kind == .none }),
            ("full screen, with no menu bar, still leaves a gap at the top", { crown("Mac16,11", book, builtIn: false, bar: 0).drop > 0 }),
            ("this Mac knows its own name", { Crown.model.contains(",") && !Crown.model.contains("\0") }),
            ("every screen here gets a crown that fits it", { NSScreen.screens.allSatisfy { s in let c = Crown.on(s); return s.frame.minX...s.frame.maxX ~= c.middle && c.size.width < Notch.room.width && c.size.height >= 20 && (c.kind == .notch) == (s.safeAreaInsets.top > 0 && !Crown.islands.contains(Crown.model)) } }),
            ("a recording goes up into the notch on every screen, above the menu bar, and the card goes away", {
                let bar = RecordingBarPresenter.shared, notch = Notch.shared
                for screen in NSScreen.screens {
                    bar.showPicker(); bar.showRecording(displayID: ActiveDisplayResolver.displayID(for: screen)); try await Task.sleep(for: .milliseconds(300))
                    guard let w = notch.window, w.isVisible, notch.moment == .live, abs(w.frame.maxY - screen.frame.maxY) < 1, abs(w.frame.midX - Crown.on(screen).middle) < 1, w.level > .statusBar, bar.barFrame == nil else { throw CutError("\(screen.localizedName): \(String(describing: notch.window?.frame))") }
                    bar.hide()
                    // It takes 0.8 seconds. A busy Mac gets a little longer.
                    for _ in 0..<60 where notch.up || notch.window?.isVisible == true { try await Task.sleep(for: .milliseconds(50)) }
                    guard !notch.up, notch.window?.isVisible == false else { throw CutError("it stayed") }
                }
                return true
            }),
            ("folded it's as low as the notch, under the pointer it opens, and it closes again", {
                let bar = RecordingBarPresenter.shared, notch = Notch.shared
                bar.showRecording(displayID: NSScreen.main.flatMap(ActiveDisplayResolver.displayID)); try await Task.sleep(for: .milliseconds(700)); let shut = notch.shape
                notch.pointer(true); try await Task.sleep(for: .milliseconds(700)); let open = notch.shape
                notch.pointer(false); try await Task.sleep(for: .milliseconds(1000)); let again = notch.shape; bar.hide(); try await Task.sleep(for: .milliseconds(900))
                guard abs(shut.height - notch.crown.size.height) < 1, open.height > shut.height + 60, abs(again.height - shut.height) < 1 else { throw CutError("\(shut) \(open) \(again)") }
                return true
            }),
            ("clicks beside it go to whatever is behind", {
                let bar = RecordingBarPresenter.shared, notch = Notch.shared
                bar.showRecording(displayID: nil); try await Task.sleep(for: .milliseconds(700)); defer { bar.hide() }
                guard let view = notch.window?.contentView, let frame = view.superview else { return false }
                let inside = view.convert(CGPoint(x: notch.shape.midX, y: notch.shape.midY), to: frame), below = view.convert(CGPoint(x: notch.shape.midX, y: notch.shape.maxY + 60), to: frame)
                return view.hitTest(inside) != nil && view.hitTest(below) == nil
            }),
            ("it never takes the keyboard", { Notch.shared.count(3, of: 3, displayID: nil); defer { Notch.shared.rest() }; return Notch.shared.window.map { !$0.canBecomeKey && !$0.canBecomeMain && $0.styleMask.contains(.nonactivatingPanel) } ?? false }),
            ("it stays out of recordings unless you ask", { Notch.shared.count(3, of: 3, displayID: nil); defer { Notch.shared.rest() }; return Notch.shared.window?.sharingType == (GibbonPreferences.includeAppWindowsInCaptures ? .readOnly : NSWindow.SharingType.none) }),
            ("three, two, one happens up there, and turns into the recording without a gap", {
                let notch = Notch.shared, bar = RecordingBarPresenter.shared, job = Task { await CaptureCountdownPresenter.shared.runIfNeeded(seconds: 2, displayID: nil, notch: true) }
                try await Task.sleep(for: .milliseconds(400)); guard notch.moment == .count(2, of: 2) else { throw CutError("\(notch.moment)") }
                guard await job.value else { return false }
                bar.showRecording(displayID: nil); try await Task.sleep(for: .milliseconds(800)); let live = notch.moment == .live && notch.window?.isVisible == true
                bar.hide(); try await Task.sleep(for: .milliseconds(900)); return live && !notch.up
            }),
            ("calling the count off puts it away", {
                let job = Task { await CaptureCountdownPresenter.shared.runIfNeeded(seconds: 3, displayID: nil, notch: true) }
                try await Task.sleep(for: .milliseconds(400)); CaptureCountdownPresenter.shared.cancel(); let went = await job.value
                try await Task.sleep(for: .milliseconds(950)); return !went && !Notch.shared.up
            }),
            ("a screenshot's count stays where it was", {
                let job = Task { await CaptureCountdownPresenter.shared.runIfNeeded(seconds: 1, displayID: nil) }
                try await Task.sleep(for: .milliseconds(300)); let up = Notch.shared.up; _ = await job.value; return !up
            }),
            ("a saved take says so, then he lets go", {
                let notch = Notch.shared; notch.live(me: true, displayID: nil); notch.rest(); notch.saved(74); try await Task.sleep(for: .milliseconds(1200))
                let said = notch.moment == .saved(74); try await Task.sleep(for: .milliseconds(3100)); return said && !notch.up
            }),
            ("a take with nothing in it doesn't say got it", { Notch.shared.saved(0); Notch.shared.saved(.nan); return !Notch.shared.up }),
            ("your own picture can be folded away, and comes back open next time", {
                let notch = Notch.shared; notch.live(me: true, displayID: nil); let first = notch.open; notch.folded = true; let shut = !notch.open
                notch.rest(); try await Task.sleep(for: .milliseconds(900)); notch.live(me: true, displayID: nil); defer { notch.rest() }; return first && shut && notch.open
            }),
            ("start over, thirty times, ends with one window up and then none", {
                let bar = RecordingBarPresenter.shared; for _ in 0..<30 { bar.showRecording(displayID: nil); bar.hide() }; bar.showRecording(displayID: nil); try await Task.sleep(for: .milliseconds(600))
                let up = Notch.shared.moment == .live; bar.hide(); try await Task.sleep(for: .milliseconds(900)); return up && NSApp.windows.filter { $0.isVisible && $0 === Notch.shared.window }.isEmpty
            }),
            ("every one of his moves is there, cut out, with something in it", {
                for move in GibbonMove.allCases {
                    let all = GibbonMoves.read(move); guard all.count > 20, all.allSatisfy({ $0.width == GibbonMove.side && $0.height == GibbonMove.side }) else { throw CutError("\(move): \(all.count)") }
                    let map = NSBitmapImageRep(cgImage: all[move == .climb ? 0 : all.count / 2]); func see(_ x: Int, _ y: Int) -> CGFloat { map.colorAt(x: x, y: y)?.alphaComponent ?? 0 }
                    let shown = stride(from: 0, to: 288, by: 6).reduce(0) { sum, y in sum + stride(from: 0, to: 288, by: 6).filter { see($0, y) > 0.9 }.count }
                    // The ground is gone, and he isn't.
                    guard see(280, 280) == 0, (150...900).contains(shown) else { throw CutError("\(move): \(shown) dots of 2304, corner \(see(280, 280))") }
                }
                return true
            }),
            ("he never asks for a picture that isn't there, at any moment, not even with none at all", {
                let counts: [GibbonMove: Int] = [.play: 112, .climb: 71, .cheer: 82, .doze: 53]
                for act in [GibbonAct.arrive, .leave, .peek, .doze, .cheer, .listen] { for step in -10..<4000 {
                    let t = Double(step) / 100
                    if let (move, index) = act.picture(at: t, counts: counts), !(0..<counts[move]!).contains(index) { throw CutError("\(act) at \(t): \(move) \(index)") }
                    guard act.picture(at: t, counts: [:]) == nil, act.picture(at: t, counts: counts.mapValues { _ in 1 }).map({ $0.index == 0 }) ?? true else { throw CutError("\(act) at \(t), nothing to show") }
                } }
                return GibbonAct.leave.picture(at: 2, counts: counts) == nil && GibbonAct.peek.picture(at: 9, counts: counts) == nil && GibbonAct.arrive.picture(at: 0, counts: counts)?.index == 70 && GibbonAct.cheer.picture(at: 60, counts: counts)?.index == 81
            }),
            ("he looks in once a minute, and naps while you pause", {
                NotchVisitor.act(paused: false, minute: 1, last: 0) == .peek && NotchVisitor.act(paused: false, minute: 1, last: 1) == nil && NotchVisitor.act(paused: false, minute: 0, last: 0) == nil && NotchVisitor.act(paused: true, minute: 2, last: 1) == .doze
            }),
            ("his pictures are let go when the notch is empty", {
                let notch = Notch.shared; notch.count(3, of: 3, displayID: nil); await GibbonMoves.shared.ready(); let had = GibbonMoves.shared.frames.count
                notch.rest(); try await Task.sleep(for: .milliseconds(1000)); return had == GibbonMove.allCases.count && GibbonMoves.shared.frames.isEmpty && !notch.up
            }),
            ("switched off, nothing goes up there", {
                UserDefaults.standard.set(false, forKey: Notch.key); defer { UserDefaults.standard.removeObject(forKey: Notch.key) }
                let bar = RecordingBarPresenter.shared; bar.showRecording(displayID: nil); try await Task.sleep(for: .milliseconds(300)); let card = bar.barFrame != nil && !Notch.shared.up; Notch.shared.saved(5); bar.hide(); return card && !Notch.shared.up
            }),
        ]

        /// The whole visit as numbered pictures, twenty a second: the count, a take, a pause, and the take is safe.
        static func film(into folder: URL) {
            NSApplication.shared.setActivationPolicy(.accessory)
            let screen = RecorderPose(state: .recording, source: .screen), rest = RecorderPose(state: .paused, source: .screen), crown = macs[0].1
            Task {
                await GibbonMoves.shared.ready()
                let window = NSWindow(contentRect: CGRect(x: -9000, y: -9000, width: 520, height: 260), styleMask: .borderless, backing: .buffered, defer: false)
                window.isReleasedWhenClosed = false; window.appearance = NSAppearance(named: .darkAqua)
                let host = NSHostingView(rootView: AnyView(EmptyView())); window.contentView = host; window.orderBack(nil)
                var number = 0
                for (pose, seconds, near, start) in [(screen, 3.0, false, 0.0), (screen, 5.0, true, 2.2), (rest, 2.4, false, 0), (screen, 3.4, false, 0)] {
                    let part = number == 0 ? 0 : near ? 1 : pose.state == .paused ? 2 : 3
                    for step in 0..<Int(seconds * 20) {
                        let t = Double(step) / 20, moment: Notch.Moment = part == 0 ? .count(3 - Int(t), of: 3) : part == 3 ? .saved(74) : .live
                        if step == 0 || part == 0 { Notch.shared.pose(moment, crown: crown, me: false, near: near) }
                        host.rootView = AnyView(ZStack(alignment: .top) {
                            LinearGradient(colors: [Color(red: 0.35, green: 0.55, blue: 0.75), Color(red: 0.85, green: 0.70, blue: 0.60)], startPoint: .top, endPoint: .bottom)
                            Rectangle().fill(.white.opacity(0.25)).frame(height: 33)
                            NotchView(pose: pose, at: start + t)
                        }.frame(width: 520, height: 260))
                        try? await Task.sleep(for: .milliseconds(50))
                        if let map = host.bitmapImageRepForCachingDisplay(in: host.bounds) { host.cacheDisplay(in: host.bounds, to: map); try? map.representation(using: .png, properties: [:])?.write(to: folder.appendingPathComponent(String(format: "film-%04d.png", number))) }
                        number += 1
                    }
                }
                exit(0)
            }
        }

        /// Every moment on every kind of Mac, over a menu bar and a wallpaper.
        static func shots(into folder: URL, face: NSImage?) {
            NSApplication.shared.setActivationPolicy(.accessory)
            let screen = RecorderPose(state: .recording, face: face, source: .screen), me = RecorderPose(state: .recording, face: face, source: .me)
            let states: [(String, RecorderPose, Notch.Moment, Bool, Bool, Bool)] = [
                ("1-count", screen, .count(3, of: 3), false, false, false), ("2-folded", screen, .live, false, false, false), ("3-open", screen, .live, false, true, false),
                ("4-paused", RecorderPose(state: .paused, source: .screen), .live, false, true, false), ("5-me", me, .live, true, false, false), ("6-me-folded", me, .live, true, false, true), ("7-saved", screen, .saved(74), false, false, false), ("8-paused-folded", RecorderPose(state: .paused, source: .screen), .live, false, false, false),
            ]
            Task {
                await GibbonMoves.shared.ready()
                for (mac, crown) in macs {
                    for (title, pose, moment, isMe, near, folded) in states {
                        Notch.shared.pose(moment, crown: crown, me: isMe, near: near, folded: folded)
                        let bar = crown.kind == .notch ? 33.0 : crown.kind == .island ? 38 : 30
                        let view = ZStack(alignment: .top) {
                            LinearGradient(colors: [Color(red: 0.35, green: 0.55, blue: 0.75), Color(red: 0.85, green: 0.70, blue: 0.60)], startPoint: .top, endPoint: .bottom)
                            Rectangle().fill(.white.opacity(0.25)).frame(height: bar)
                            // What the hardware hides, in red, so nothing important may sit on it.
                            NotchView(pose: pose)
                            if crown.kind != .none { RoundedRectangle(cornerRadius: crown.kind == .island ? 20 : 8).stroke(.red.opacity(0.7), lineWidth: 1).frame(width: crown.size.width, height: crown.size.height).padding(.top, crown.drop) }
                        }.frame(width: Notch.room.width, height: Notch.room.height)
                        let window = NSWindow(contentRect: CGRect(x: -9000, y: -9000, width: Notch.room.width, height: Notch.room.height), styleMask: .borderless, backing: .buffered, defer: false)
                        window.isReleasedWhenClosed = false; window.appearance = NSAppearance(named: .darkAqua); let host = NSHostingView(rootView: view); window.contentView = host; window.orderBack(nil)
                        try? await Task.sleep(for: .milliseconds(500))
                        if let map = host.bitmapImageRepForCachingDisplay(in: host.bounds) { host.cacheDisplay(in: host.bounds, to: map); try? map.representation(using: .png, properties: [:])?.write(to: folder.appendingPathComponent("\(mac)-\(title).png")) }
                        window.close()
                    }
                }
                exit(0)
            }
        }
    }
#endif
