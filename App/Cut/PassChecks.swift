//  PassChecks.swift
//  Debug only. The setup page: its cases, and pictures of every state. No real permission is read or asked for.

#if DEBUG
    import AVFoundation
    import SwiftUI

    @MainActor
    enum PassChecks {
        /// A Mac made of code.
        final class FakeMac {
            var says: [Pass: Passes.State] = [.screen: .ok, .microphone: .ok, .camera: .ok, .keys: .ok]
            var plugged: Set<Pass> = [.microphone, .camera], asked: [Pass] = [], opened: [Pass] = [], usesCamera = false
            let store: UserDefaults
            init() { let name = "ai.sloosh.gibbon.check.\(UUID().uuidString)"; store = UserDefaults(suiteName: name)!; store.removePersistentDomain(forName: name) }
            func passes() -> Passes {
                let p = Passes(store: store) { self.says[$0]! }
                p.ask = { self.asked.append($0); self.says[$0] = .ok }
                p.open = { self.opened.append($0) }
                p.plugged = { self.plugged }
                p.wantsCamera = { self.usesCamera }
                p.hear = {}
                p.patience = 0.02
                p.refresh()
                return p
            }
        }

        static let all: [(String, () async throws -> Bool)] = [
            ("everything allowed says nothing", { let p = FakeMac().passes(); return p.trouble == nil && !p.wantsSetup }),
            ("every state of every pass has words, and a button unless nothing can be done", {
                for pass in Pass.allCases { for state in Passes.State.allCases {
                    let says = Passes.advice(pass, state)
                    guard !says.title.isEmpty, says.text.count > 10, (says.button == nil) == (state == .ok || state == .locked) else { throw CutError("\(pass) \(state)") }
                } }
                return true
            }),
            ("no screen opens the setup window once, then only a note", {
                let mac = FakeMac(); mac.says[.screen] = .off; let p = mac.passes()
                guard p.wantsSetup, p.trouble == .screen else { return false }
                p.setupClosed()
                return !p.wantsSetup && !mac.passes().wantsSetup && mac.passes().trouble == .screen
            }),
            ("a screen that is lost again opens the setup window again", {
                let mac = FakeMac(); mac.says[.screen] = .off; let p = mac.passes(); p.setupClosed()
                mac.says[.screen] = .ok; p.refresh(); mac.says[.screen] = .off; p.refresh(); return p.wantsSetup
            }),
            ("not asked yet is asked, never sent to System Settings", {
                let mac = FakeMac(); mac.says[.microphone] = .ask; let p = mac.passes(); p.fix(.microphone)
                return await until { p.ok(.microphone) } && mac.asked == [.microphone] && mac.opened.isEmpty
            }),
            ("said no goes to the right page, because macOS won't ask twice", {
                let mac = FakeMac(); for pass in Pass.allCases where pass != .screen { mac.says[pass] = .off }; let p = mac.passes()
                for pass in [Pass.microphone, .camera, .keys] { p.fix(pass) }
                return mac.asked.isEmpty && mac.opened == [.microphone, .camera, .keys]
            }),
            ("back with the switch on is simply fine", { let mac = FakeMac(); mac.says[.camera] = .off; let p = mac.passes(); p.fix(.camera); mac.says[.camera] = .ok; await p.back(); return p.ok(.camera) }),
            ("back and still off explains the switch that lies", { let mac = FakeMac(); mac.says[.microphone] = .off; let p = mac.passes(); p.fix(.microphone); await p.back(); return p.state(.microphone) == .stuck }),
            ("back a moment before macOS knows is not stuck", {
                let mac = FakeMac(); mac.says[.camera] = .off; let p = mac.passes(); p.patience = 0.2; p.fix(.camera)
                Task { try? await Task.sleep(for: .milliseconds(50)); mac.says[.camera] = .ok }
                await p.back(); return p.ok(.camera)
            }),
            ("coming back without having gone to System Settings changes nothing", { let mac = FakeMac(); mac.says[.microphone] = .off; let p = mac.passes(); await p.back(); return p.state(.microphone) == .off }),
            ("stuck goes away when it works", { let mac = FakeMac(); mac.says[.camera] = .off; let p = mac.passes(); p.fix(.camera); await p.back(); mac.says[.camera] = .ok; p.refresh(); mac.says[.camera] = .off; p.refresh(); return p.state(.camera) == .off }),
            ("nothing plugged in is not a permission problem", { let mac = FakeMac(); mac.plugged = []; let p = mac.passes(); await p.glance(); return p.state(.microphone) == .gone && p.trouble == .microphone }),
            ("plugging one in clears it", { let mac = FakeMac(); mac.plugged = []; let p = mac.passes(); await p.glance(); mac.plugged = [.microphone]; p.fix(.microphone); return await until { p.ok(.microphone) } }),
            ("said no wins over nothing plugged in", { let mac = FakeMac(); mac.plugged = []; mac.says[.microphone] = .off; let p = mac.passes(); await p.glance(); return p.state(.microphone) == .off }),
            ("a camera nobody uses is not worth a note", { let mac = FakeMac(); mac.says[.camera] = .off; let quiet = mac.passes().trouble == nil; mac.usesCamera = true; return quiet && mac.passes().trouble == .camera }),
            ("clicks and keys never nag", { let mac = FakeMac(); mac.says[.keys] = .off; return mac.passes().trouble == nil }),
            ("the screen comes before the microphone", { let mac = FakeMac(); mac.says[.screen] = .ask; mac.says[.microphone] = .off; return mac.passes().trouble == .screen }),
            ("not now is remembered for the microphone, and only until next time for the screen", {
                let mac = FakeMac(); mac.says[.microphone] = .off; mac.says[.screen] = .off; let p = mac.passes(); p.hush(.screen); p.hush(.microphone)
                guard p.trouble == nil else { return false }
                let again = mac.passes(); guard again.trouble == .screen else { return false }
                again.hush(.screen); return again.trouble == nil
            }),
            ("a hushed problem that comes back speaks up", { let mac = FakeMac(); mac.says[.microphone] = .off; let p = mac.passes(); p.hush(.microphone); mac.says[.microphone] = .ok; p.refresh(); mac.says[.microphone] = .off; p.refresh(); return p.trouble == .microphone }),
            ("being stuck does not bring back a hushed note", { let mac = FakeMac(); mac.says[.microphone] = .off; let p = mac.passes(); p.hush(.microphone); p.fix(.microphone); await p.back(); return p.state(.microphone) == .stuck && p.trouble == nil }),
            ("a managed Mac offers no button that can't work", { let mac = FakeMac(); mac.says[.camera] = .locked; let p = mac.passes(); p.fix(.camera); return mac.asked.isEmpty && mac.opened.isEmpty && Passes.state(.restricted) == .locked && Passes.state(.denied) == .off }),
            ("a take without permission opens the setup page, not an alert", {
                let take = CameraTake(); var went: Pass?, told = false; take.showsMirror = false
                take.find = { throw PassError(pass: .camera) }; take.fix = { went = $0 }; take.tell = { _, _ in told = true }; take.start()
                return await until { went == .camera } && !told && take.stage == .idle
            }),
            ("asking macOS how things stand doesn't hold up the window", {
                let p = Passes(store: FakeMac().store), first = Date(); ScreenPass.shared.look(); print("the screen alone: \(-first.timeIntervalSinceNow * 1000) ms")
                let began = Date(); for _ in 0..<20 { p.refresh() }
                let ms = -began.timeIntervalSinceNow * 50; await p.look(); guard ms < 16 else { throw CutError("\(ms) ms each") }; print("one look takes \(String(format: "%.2f", ms)) ms"); return true
            }),
            ("every link leads to System Settings", { Set(Pass.allCases.map(\.link)).count == 4 && Pass.allCases.allSatisfy { $0.link.scheme == "x-apple.systempreferences" } }),
            ("the Mac is told why, in our words", { ["NSCameraUsageDescription", "NSMicrophoneUsageDescription", "NSScreenCaptureUsageDescription"].allSatisfy { ((Bundle.main.object(forInfoDictionaryKey: $0) as? String) ?? "").count > 20 } }),
        ]
        private static func until(_ done: () -> Bool) async -> Bool {
            for _ in 0..<200 { if done() { return true }; try? await Task.sleep(for: .milliseconds(10)) }
            return done()
        }

        /// Every state of the setup window, side by side, by day and by night.
        static func shots(into folder: URL) {
            let ok: [Pass: Passes.State] = [.screen: .ok, .microphone: .ok, .camera: .ok, .keys: .ok]
            let all: [(String, [Pass: Passes.State], Pass?)] = [
                ("new", [.screen: .ask, .microphone: .ask, .camera: .ask, .keys: .ask], nil), ("off", [.screen: .off, .microphone: .ok, .camera: .ok, .keys: .ask], nil),
                ("stuck", [.screen: .stuck, .microphone: .ok, .camera: .ok, .keys: .ask], nil), ("reopen", [.screen: .reopen, .microphone: .ok, .camera: .off, .keys: .ask], nil),
                ("mic", [.screen: .ok, .microphone: .off, .camera: .ok, .keys: .ask], nil), ("locked", [.screen: .ok, .microphone: .ok, .camera: .locked, .keys: .ok], .camera),
                ("gone", [.screen: .ok, .microphone: .gone, .camera: .gone, .keys: .ok], .microphone), ("done", ok, nil),
            ]
            Task {
                for dark in [false, true] {
                    for (name, states, first) in all {
                        let passes = Passes.shared, model = OnboardingModel()
                        passes.pose(states)
                        model.fixing = name != "new"
                        model.first = first
                        if name == "new" { model.go(to: .permissions) }
                        await picture(OnboardingView(model: model), OnboardingWindowController.size, dark, folder.appendingPathComponent("\(dark ? "dark" : "light")-\(name).png"))
                    }
                    for (i, states) in [[Pass.screen: Passes.State.off], [.screen: .ok, .microphone: .off], [.screen: .ok, .microphone: .gone]].enumerated() {
                        Passes.shared.pose(states)
                        await picture(PassSheet { Label("Record", systemImage: "record.circle").font(.system(size: 16, weight: .bold)).foregroundStyle(.white).frame(maxWidth: .infinity).frame(height: 44).background(.red, in: .capsule) }.frame(width: 270).frame(maxHeight: .infinity, alignment: .bottom).background(Color(nsColor: .windowBackgroundColor)), CGSize(width: 270, height: 330), dark, folder.appendingPathComponent("\(dark ? "dark" : "light")-note\(i).png"))
                    }
                }
                exit(0)
            }
        }
        private static func picture(_ view: some View, _ size: CGSize, _ dark: Bool, _ url: URL) async {
            let window = NSWindow(contentRect: CGRect(origin: CGPoint(x: -9000, y: -9000), size: size), styleMask: .borderless, backing: .buffered, defer: false)
            window.appearance = NSAppearance(named: dark ? .darkAqua : .aqua)
            window.isReleasedWhenClosed = false
            let host = NSHostingView(rootView: view.frame(width: size.width, height: size.height))
            host.sizingOptions = []
            window.contentView = host
            window.setContentSize(size)
            window.orderBack(nil)
            try? await Task.sleep(for: .milliseconds(1500))
            if let view = window.contentView, let map = view.bitmapImageRepForCachingDisplay(in: view.bounds) {
                view.cacheDisplay(in: view.bounds, to: map)
                try? map.representation(using: .png, properties: [:])?.write(to: url)
            }
            window.close()
        }
    }
#endif
