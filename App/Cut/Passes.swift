//  Passes.swift
//  Everything macOS can keep from Gibbon, what state each one is in, and what the person should do about it.
//  The setup window, Settings and the note in the main window all read from here, so they never disagree.
//  The screen has a few tricks of its own. Those live in ScreenPass.

import AVFoundation
import AppKit
import IOKit.hid

nonisolated enum Pass: String, CaseIterable, Identifiable {
    case screen, microphone, camera, keys
    var id: Self { self }
    var name: String { ["screen": "Screen", "microphone": "Microphone", "camera": "Camera", "keys": "Clicks and keys"][rawValue]! }
    var icon: String { ["screen": "macbook", "microphone": "mic.fill", "camera": "video.fill", "keys": "cursorarrow.click"][rawValue]! }
    var why: String {
        ["screen": "To record your screen, a window or an area.", "microphone": "Films are cut from what you say.", "camera": "To put your face in the film.", "keys": "Smoother pointer, and keys on screen. You can skip it."][rawValue]!
    }
    /// What macOS calls the page with the switch.
    var page: String { ["screen": "Screen & System Audio Recording", "microphone": "Microphone", "camera": "Camera", "keys": "Input Monitoring"][rawValue]! }
    var link: URL {
        let anchor = ["screen": "ScreenCapture", "microphone": "Microphone", "camera": "Camera", "keys": "ListenEvent"][rawValue]!
        return URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_\(anchor)")!
    }
    /// Without it there is nothing to record.
    var needed: Bool { self == .screen }
}

@MainActor @Observable
final class Passes {
    static let shared = Passes()

    /// ask: nobody was asked yet. off: somebody said no. stuck: they came back from System Settings and it is still off.
    /// locked: this Mac is managed. reopen: allowed, but macOS wants Gibbon to start again. gone: nothing is plugged in.
    nonisolated enum State: String, CaseIterable, Sendable { case ok, ask, off, stuck, locked, reopen, gone }

    private(set) var states: [Pass: State] = [:]
    func state(_ pass: Pass) -> State { states[pass] ?? .ask }
    func ok(_ pass: Pass) -> Bool { state(pass) == .ok }

    // What the Mac says. Checks replace these.
    @ObservationIgnored var read: (Pass) -> State
    @ObservationIgnored var ask: (Pass) async -> Void = Passes.ask
    @ObservationIgnored var open: (Pass) -> Void = { NSWorkspace.shared.open($0.link) }
    @ObservationIgnored var plugged: () async -> Set<Pass> = Passes.plugged
    @ObservationIgnored var wantsCamera: () -> Bool = { !GibbonPreferences.recordingCameraDeviceID.isEmpty || UserDefaults.standard.string(forKey: "recorderSource") == RecorderSource.me.rawValue }
    @ObservationIgnored var patience = 3.0
    @ObservationIgnored let store: UserDefaults

    /// Asking macOS can take 60 ms, so the real Mac is asked off the main thread and `read` only looks at the last answer.
    @ObservationIgnored var hear: () async -> Void = Passes.hear
    private static var heard: [Pass: State] = [:]
    private static func hear() async {
        heard = await Task.detached {
            func av(_ kind: AVMediaType) -> State { state(AVCaptureDevice.authorizationStatus(for: kind)) }
            let keys = IOHIDCheckAccess(kIOHIDRequestTypeListenEvent)
            return [.microphone: av(.audio), .camera: av(.video), .keys: keys == kIOHIDAccessTypeGranted ? .ok : keys == kIOHIDAccessTypeDenied ? .off : .ask]
        }.value
    }
    /// Ask, then show.
    func look() async {
        await hear()
        refresh()
    }

    @ObservationIgnored private var devices: Set<Pass> = [.microphone, .camera]
    /// Sent to System Settings, and not back yet.
    @ObservationIgnored private var away: Set<Pass> = []
    private var stuck: Set<Pass> = []
    private var hushed: Set<String>
    @ObservationIgnored private var watchers = 0
    @ObservationIgnored private var watch: Task<Void, Never>?
    @ObservationIgnored private var posed = false

    init(store: UserDefaults = .standard, read: @escaping (Pass) -> State = Passes.read) {
        self.read = read
        self.store = store
        hushed = Set(store.stringArray(forKey: "passesHushed") ?? [])
        refresh()
    }

    // MARK: Looking

    func refresh() {
        guard !posed else { return }
        var next: [Pass: State] = [:]
        for pass in Pass.allCases {
            var now = read(pass)
            if now != .off { stuck.remove(pass) }
            if now == .off, stuck.contains(pass) { now = .stuck }
            if now == .ok || now == .ask, pass == .microphone || pass == .camera, !devices.contains(pass) { now = .gone }
            next[pass] = now
        }
        if next != states { states = next }
        if ok(.screen), store.bool(forKey: Self.skippedKey) { store.removeObject(forKey: Self.skippedKey) }
        // A problem that went away may speak up again when it returns.
        let still = hushed.filter { note in next.contains { note == "\($0.key.rawValue) \(Self.kind($0.value))" } }
        if still != hushed { hushed = still; store.set(Array(still), forKey: "passesHushed") }
    }
    /// One look, for when the window comes to the front. Nothing keeps running.
    func glance() async {
        guard !posed else { return }
        devices = await plugged()
        if self === Passes.shared, ScreenPass.shared.step == .turnOn { await ScreenPass.shared.check() }
        await back()
    }
    /// They were in System Settings and now they're here again. macOS can be a moment late, so give it a chance first.
    func back() async {
        await look()
        let went = away.filter { state($0) == .off }
        away = []
        guard !went.isEmpty else { return }
        try? await Task.sleep(for: .seconds(patience))
        await hear()
        for pass in went where read(pass) == .off { stuck.insert(pass) }
        refresh()
    }

    /// macOS never says when a switch was flipped, so somebody has to keep looking while the switches are on screen.
    func beginWatching() {
        watchers += 1
        guard watch == nil, !posed else { return }
        watch = Task { [weak self] in
            if let seen = await self?.plugged() { self?.devices = seen }
            while !Task.isCancelled {
                if self === Passes.shared { ScreenPass.shared.wait() }
                await self?.look()
                try? await Task.sleep(for: .seconds(1))
            }
        }
    }
    func endWatching() {
        watchers = max(0, watchers - 1)
        guard watchers == 0 else { return }
        watch?.cancel()
        watch = nil
        if self === Passes.shared, !RecordingBarPresenter.shared.shown { ScreenPass.shared.rest() }
    }

    // MARK: Doing something about it

    func fix(_ pass: Pass) {
        switch state(pass) {
        case .ok, .locked: return
        case .gone: Task { devices = await plugged(); await look() }
        case .ask: Task { await ask(pass); await look() }
        case .reopen: ScreenPass.shared.next()
        case .off, .stuck:
            away.insert(pass)
            if pass == .screen { ScreenPass.shared.wait() }
            open(pass)
        }
    }

    // MARK: What to say

    struct Advice: Equatable { let title: String, text: String, button: String?, icon: String }
    func advice(_ pass: Pass) -> Advice { Self.advice(pass, state(pass)) }
    static func advice(_ pass: Pass, _ state: State) -> Advice {
        let it = pass == .screen ? "your screen" : pass == .microphone ? "the microphone" : pass == .camera ? "the camera" : "clicks and keys"
        let cant = ["screen": "Gibbon can't see your screen", "microphone": "Gibbon can't hear you", "camera": "Gibbon can't see you", "keys": "Clicks and keys are off"][pass.rawValue]!
        switch state {
        case .ok: return .init(title: pass.name, text: pass.why, button: nil, icon: "checkmark")
        case .ask:
            let text = pass == .screen || pass == .keys ? "Your Mac will ask. Pick Open System Settings, then switch Gibbon on." : "Your Mac will ask. Say yes and you're done."
            return .init(title: "Let Gibbon use \(it)", text: text, button: "Allow", icon: "hand.raised.fill")
        case .off:
            return .init(title: cant, text: "Find Gibbon under \(pass.page) and switch it on. Then come back here.", button: "Open Settings", icon: "gearshape.fill")
        case .stuck:
            return .init(title: "Still off", text: "Does the switch look on already? Switch it off and on again. If that doesn't help, pick Gibbon in the list, press the minus, then add it again with the plus.", button: "Open Settings", icon: "gearshape.fill")
        case .locked:
            return .init(title: "\(pass.name) is locked on this Mac", text: "Whoever looks after this Mac has switched it off. Ask them to allow it for Gibbon.", button: nil, icon: "lock.fill")
        case .reopen:
            return .init(title: "One last thing", text: "It's switched on. Gibbon has to open again before your Mac lets it look. That takes a second.", button: "Reopen Gibbon", icon: "arrow.clockwise")
        case .gone:
            let (title, plug) = pass == .microphone ? ("No microphone here", "Plug one in or connect your headphones.") : ("No camera here", "Plug one in, or record without your face.")
            return .init(title: title, text: plug, button: "Look again", icon: "arrow.clockwise")
        }
    }

    // MARK: Speaking up

    /// Being stuck is the same problem as being off.
    private static func kind(_ state: State) -> String { state == .stuck ? "off" : state.rawValue }
    /// The one thing worth a note in the main window. Clicks and keys never are, and a camera only for somebody who uses one.
    var trouble: Pass? {
        Pass.allCases.first { pass in
            let now = state(pass)
            let matters = switch pass {
            case .screen: now != .ok
            case .microphone: [.off, .stuck, .locked, .gone].contains(now)
            case .camera: [.off, .stuck, .locked].contains(now) && wantsCamera()
            case .keys: false
            }
            return matters && !hushed.contains("\(pass.rawValue) \(Self.kind(now))")
        }
    }
    func hush(_ pass: Pass) {
        hushed.insert("\(pass.rawValue) \(Self.kind(state(pass)))")
        // No screen means no recording, so that note is back the next time Gibbon opens.
        store.set(Array(hushed).filter { !$0.hasPrefix(Pass.screen.rawValue) }, forKey: "passesHushed")
    }
    private static let skippedKey = "passesSkipped"
    /// Open the setup window by itself? Once. After somebody closed it, the note in the main window is enough.
    var wantsSetup: Bool { !ok(.screen) && !store.bool(forKey: Self.skippedKey) }
    func setupClosed() { if !ok(.screen) { store.set(true, forKey: Self.skippedKey) } }

    // MARK: The real Mac

    static func read(_ pass: Pass) -> State {
        switch pass {
        case .screen:
            ScreenPass.shared.look()
            switch ScreenPass.shared.step { case .fine: return .ok; case .ask: return .ask; case .turnOn: return .off; case .reopen: return .reopen }
        default: return heard[pass] ?? .ask
        }
    }
    nonisolated static func state(_ status: AVAuthorizationStatus) -> State {
        switch status { case .authorized: .ok; case .notDetermined: .ask; case .restricted: .locked; default: .off }
    }
    private static func ask(_ pass: Pass) async {
        switch pass {
        case .screen: ScreenPass.shared.next()
        case .microphone: _ = await AVCaptureDevice.requestAccess(for: .audio)
        case .camera: _ = await AVCaptureDevice.requestAccess(for: .video)
        case .keys: _ = CGRequestListenEventAccess()
        }
    }
    /// macOS can take a second to list its cameras, so not on the main thread.
    private static func plugged() async -> Set<Pass> {
        await Task.detached {
            var all: Set<Pass> = []
            if AVCaptureDevice.default(for: .audio) != nil { all.insert(.microphone) }
            if AVCaptureDevice.default(for: .video) != nil || !RecordingDeviceCatalog.cameras().isEmpty { all.insert(.camera) }
            return all
        }.value
    }

    #if DEBUG
        /// For pictures of the window.
        func pose(_ states: [Pass: State]) {
            posed = true
            hushed = []
            self.states = states
        }
    #endif
}

/// A take that could not start because macOS, or a missing plug, was in the way.
nonisolated struct PassError: LocalizedError {
    let pass: Pass
    var gone = false
    var errorDescription: String? { gone ? "There is no \(pass.rawValue) to record with." : "Gibbon isn't allowed to use the \(pass.rawValue) yet." }
}
