//  CameraTake.swift
//  The camera and microphone straight to one movie, with a small round mirror so you can see yourself.

import AVFoundation
import SwiftUI

/// What a camera take needs from a camera. The real one is `Lens`. Checks.swift brings one that misbehaves on purpose.
nonisolated protocol CameraLens: AnyObject, Sendable {
    /// Slow, so never on the main thread.
    func open() throws
    func close()
    @MainActor func mirror() -> CALayer?
    /// Takes the picture off the camera. Always before `close`.
    @MainActor func letGo()
    /// `ended` is called once: when the movie is closed, or when the camera gave up. The text is what went wrong.
    @MainActor func record(to url: URL, ended: @escaping @Sendable (String?) -> Void)
    @MainActor func stop()
    @MainActor func pause(_ now: Bool)
}

@MainActor @Observable
final class CameraTake {
    static let shared = CameraTake()
    enum Stage { case idle, opening, recording, saving }
    private(set) var stage = Stage.idle
    private(set) var began = Date()
    private(set) var paused = false
    /// The live picture, while there is one.
    private(set) var mirror: CALayer?
    @ObservationIgnored private var rested = 0.0
    @ObservationIgnored private var pausedAt = Date()
    var elapsed: Double { stage == .recording ? (paused ? pausedAt : Date()).timeIntervalSince(began) - rested : 0 }
    /// What happens to the take once it is closed: keep it, throw it away, or throw it away and go again.
    private enum After { case keep, bin, again }
    @ObservationIgnored private var after = After.keep
    var isRunning: Bool { stage != .idle }

    /// Every start gets a number. Whatever comes back late with an old number cleans up after itself and touches nothing else.
    @ObservationIgnored private var turn = 0
    @ObservationIgnored private var lens: (any CameraLens)?
    @ObservationIgnored private var session: RecordingSession?
    /// The last camera on its way out. The next take waits for it, because two owners of one camera means neither gets it.
    @ObservationIgnored private var closing: Task<Void, Never>?
    @ObservationIgnored private var waiting: [CheckedContinuation<RecordingSession?, Never>] = []

    // What the world outside looks like. Checks replace these.
    @ObservationIgnored var find: () async throws -> any CameraLens = { try await Lens.find() }
    @ObservationIgnored var finished: (RecordingSession) -> Void = { TinyWindow.shared.show($0) }
    @ObservationIgnored var tell: (String, String) -> Void = { title, text in
        let alert = NSAlert()
        alert.messageText = title
        alert.informativeText = text
        NSApp.activate(ignoringOtherApps: true)
        alert.runModal()
    }
    @ObservationIgnored var fix: (Pass) -> Void = { OnboardingWindowController.fix($0) }
    @ObservationIgnored var showsMirror = true
    @ObservationIgnored var patience = 8.0

    init() {}

    func start() {
        guard stage == .idle else { return }
        stage = .opening
        turn += 1
        let mine = turn
        (paused, rested, after) = (false, 0, .keep)
        if showsMirror { RecordingBarPresenter.shared.showCamera() }
        Task {
            // The card's own picture of the camera lets go first. One camera, one owner.
            if showsMirror { await CameraRecordingManager.shared.stopPreview() }
            await closing?.value
            var lens: (any CameraLens)?
            do {
                guard mine == turn else { return }
                let found = try await find()
                lens = found
                try await Self.open(found)
                guard mine == turn else { return leave(found) }
                let session = try RecordingSessionStore.createSession()
                self.session = session
                self.lens = found
                if showsMirror { mirror = found.mirror() }
                began = Date()
                stage = .recording
                found.record(to: session.screenURL) { trouble in Task { @MainActor in await self.close(mine, trouble) } }
            } catch {
                if let lens { leave(lens) }
                guard mine == turn else { return }
                stage = .idle
                away()
                answer(nil)
                if let missing = error as? PassError { fix(missing.pass) } else { tell("The camera take did not start", error.localizedDescription) }
            }
        }
    }

    func stop() {
        switch stage {
        case .idle, .saving: return
        case .opening:
            // Nothing is on disk yet. The camera that is still opening sees an old number and closes itself.
            turn += 1
            stage = .idle
            away()
            answer(nil)
        case .recording:
            stage = .saving
            let mine = turn
            lens?.stop()
            // A camera that never answers must not hold the app. What it wrote so far is kept.
            Task {
                try? await Task.sleep(for: .seconds(patience))
                await close(mine, "The camera did not answer.")
            }
        }
    }

    func pause(_ now: Bool) {
        guard stage == .recording, now != paused else { return }
        if now { pausedAt = Date() } else { rested += Date().timeIntervalSince(pausedAt) }
        paused = now
        lens?.pause(now)
    }

    /// Asks first, because the take is gone afterwards. It rests while the question is up.
    func confirm(again: Bool) {
        guard stage == .recording else { return }
        let was = paused
        pause(true)
        let alert = NSAlert()
        alert.alertStyle = .warning
        alert.messageText = again ? "Start over?" : "Throw this take away?"
        alert.informativeText = "What you recorded so far will be gone."
        alert.addButton(withTitle: again ? "Start over" : "Throw it away").hasDestructiveAction = true
        alert.addButton(withTitle: "Keep going")
        NSApp.activate(ignoringOtherApps: true)
        guard alert.runModal() == .alertFirstButtonReturn else { return pause(was) }
        drop(again: again)
    }
    func drop(again: Bool) {
        guard stage == .recording else { return }
        after = again ? .again : .bin
        stop()
    }
    private func away() {
        mirror = nil
        if showsMirror { RecordingBarPresenter.shared.hide() }
    }

    /// For quitting: stops, and comes back once the take is safe in the library.
    func finish() async -> RecordingSession? {
        guard isRunning else { return nil }
        return await withCheckedContinuation { done in
            waiting.append(done)
            stop()
        }
    }

    private func close(_ mine: Int, _ trouble: String?) async {
        guard mine == turn, let session, let lens else { return }
        turn += 1
        stage = .saving
        self.session = nil
        self.lens = nil
        leave(lens)
        mirror = nil
        if after != .keep, waiting.isEmpty {
            RecordingSessionStore.deleteSession(session)
            let again = after == .again
            stage = .idle
            return again ? start() : away()
        }
        away()
        let take = Take(session: session)
        // Footage decides, not the error. A camera pulled out half way still leaves a good first half.
        let length = (try? await take.duration()) ?? 0
        guard length.isFinite, length > 0.1, let size = try? await take.size(of: session.screenURL) else {
            // Something is in there that will not open. It stays in the folder, and the next launch tries once more.
            let bytes = (try? FileManager.default.attributesOfItem(atPath: session.screenURL.path)[.size] as? Int) ?? 0
            if bytes < 4096 { RecordingSessionStore.deleteSession(session) }
            stage = .idle
            answer(nil)
            return tell("Nothing was recorded", trouble ?? "The camera sent no picture. Check that no other app is using it, then try again.")
        }
        FileManager.default.createFile(atPath: session.directoryURL.appendingPathComponent("camera-take").path, contents: Data())
        var manifest = CaptureManifest()
        manifest.duration = length
        manifest.pixelWidth = Int(size.width)
        manifest.pixelHeight = Int(size.height)
        manifest.includesMicrophone = true
        try? session.writeCaptureManifest(manifest)
        _ = await ScreenshotHistoryStore.shared.importRecordingSession(session)
        RecordingProjectStore.shared.reload()
        stage = .idle
        if answer(session) { return }
        if showsMirror { Notch.shared.saved(length) }
        finished(session)
    }

    /// True when someone was waiting, which only happens while quitting.
    @discardableResult private func answer(_ session: RecordingSession?) -> Bool {
        let all = waiting
        waiting = []
        all.forEach { $0.resume(returning: session) }
        return !all.isEmpty
    }

    /// The mirror lets go first. Stopping a camera needs the main thread, and so does closing a mirror
    /// that is still attached: do both at once and each waits for the other forever.
    private func leave(_ lens: any CameraLens) {
        lens.letGo()
        let before = closing
        closing = Task.detached {
            await before?.value
            lens.close()
        }
    }
    @concurrent nonisolated private static func open(_ lens: any CameraLens) async throws { try lens.open() }
}
