//  ScreenPass.swift
//  May Gibbon see the screen? macOS asks once, answers in System Settings, and often only tells an app after it reopens.
//  So the card asks here first, watches for the answer, and comes back to the same choice.

import AppKit
import ScreenCaptureKit

@MainActor @Observable
final class ScreenPass {
    static let shared = ScreenPass()
    enum Step: Equatable { case ask, turnOn, reopen, fine }

    private(set) var step = Step.ask
    var allowed: Bool { step == .fine }
    /// Swapped out by the checks.
    @ObservationIgnored var here: () -> Bool = { CGPreflightScreenCaptureAccess() }
    @ObservationIgnored var fresh: () async -> Bool = { await ScreenPass.askACopy() }
    @ObservationIgnored var works: () async -> Bool = { (try? await ScreenRecordingCapture.availableContent()) != nil }
    @ObservationIgnored var request: () -> Void = { _ = CGRequestScreenCaptureAccess() }
    @ObservationIgnored var openSettings: () -> Void = { NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_ScreenCapture")!) }
    /// This process can already record, whatever the old answer it keeps says.
    @ObservationIgnored private var proven = false
    /// It said yes and then didn't work, so its yes no longer counts.
    @ObservationIgnored private var refused = false
    @ObservationIgnored private var watch: Task<Void, Never>?

    private static let askedKey = "screenPassAsked", backKey = "screenPassComeBack"
    private var asked: Bool {
        get { UserDefaults.standard.bool(forKey: Self.askedKey) }
        set { UserDefaults.standard.set(newValue, forKey: Self.askedKey) }
    }

    /// Looks without asking anybody anything.
    @discardableResult func look() -> Bool {
        if proven || (!refused && here()) { step = .fine } else if step != .reopen { step = asked ? .turnOn : .ask }
        return allowed
    }

    /// The red button, while Gibbon can't see.
    func next() {
        if look() { return }
        if step == .reopen { return reopen() }
        let first = !asked
        asked = true
        UserDefaults.standard.set(Date(), forKey: Self.backKey)
        step = .turnOn
        // The first time, macOS shows its own question. After that it stays quiet, so open the list.
        request()
        if !first { openSettings() }
        wait()
    }

    /// From a shortcut or a link, where there may be no card yet.
    func show() {
        if UserDefaults.standard.string(forKey: "recorderSource") == RecorderSource.me.rawValue { UserDefaults.standard.set(RecorderSource.screen.rawValue, forKey: "recorderSource") }
        RecordingBarPresenter.shared.showPicker()
        next()
    }

    /// It was allowed, and then macOS said no.
    func lost() {
        proven = false
        refused = true
        asked = true
        step = .turnOn
        RecordingBarPresenter.shared.showPicker()
    }

    func wait() {
        guard !allowed, asked, watch == nil else { return }
        watch = Task { [weak self] in
            while !Task.isCancelled, let self, !self.allowed {
                await self.check()
                try? await Task.sleep(for: .seconds(1))
            }
            // Called off means somebody else may be watching by now.
            if !Task.isCancelled { self?.watch = nil }
        }
    }
    #if DEBUG
        func forget() {
            rest()
            (proven, refused, step) = (false, false, .ask)
            for key in [Self.askedKey, Self.backKey] { UserDefaults.standard.removeObject(forKey: key) }
        }
    #endif
    func rest() {
        watch?.cancel()
        watch = nil
    }
    func check() async {
        if look() || step == .reopen { return }
        guard await fresh(), !Task.isCancelled else { return }
        if await works() { proven = true; refused = false; step = .fine } else { step = .reopen }
    }

    // MARK: Coming back

    /// True once, when the last thing before Gibbon closed was asking for the screen.
    func comeBack() -> Bool {
        defer { UserDefaults.standard.removeObject(forKey: Self.backKey) }
        guard let when = UserDefaults.standard.object(forKey: Self.backKey) as? Date else { return false }
        return Date().timeIntervalSince(when) < 900
    }
    private func reopen() {
        UserDefaults.standard.set(Date(), forKey: Self.backKey)
        // Opens Gibbon again when this one is gone. Gives up after a minute, in case the person stays.
        let job = Process()
        job.executableURL = URL(fileURLWithPath: "/bin/sh")
        job.arguments = ["-c", "for i in $(seq 300); do kill -0 \"$1\" 2>/dev/null || { open \"$2\"; exit; }; sleep 0.2; done", "sh", "\(getpid())", Bundle.main.bundlePath]
        try? job.run()
        NSApp.terminate(nil)
    }

    // MARK: A second opinion

    static let question = "--can-see"
    /// macOS keeps the first answer for as long as an app runs. A copy that just started gets the new one.
    nonisolated private static func askACopy() async -> Bool {
        await withCheckedContinuation { answer in
            let copy = Process()
            copy.executableURL = Bundle.main.executableURL
            copy.arguments = [question]
            copy.standardOutput = FileHandle.nullDevice
            copy.standardError = FileHandle.nullDevice
            copy.terminationHandler = { answer.resume(returning: $0.terminationStatus == 0) }
            do { try copy.run() } catch { answer.resume(returning: false) }
        }
    }
    nonisolated static func answerIfAsked() { if CommandLine.arguments.contains("--can-see") { exit(CGPreflightScreenCaptureAccess() ? 0 : 1) } }
}
