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
}

@MainActor @Observable
final class CameraTake {
    static let shared = CameraTake()
    enum Stage { case idle, opening, recording, saving }
    private(set) var stage = Stage.idle
    private(set) var began = Date()
    var isRunning: Bool { stage != .idle }

    /// Every start gets a number. Whatever comes back late with an old number cleans up after itself and touches nothing else.
    @ObservationIgnored private var turn = 0
    @ObservationIgnored private var lens: (any CameraLens)?
    @ObservationIgnored private var session: RecordingSession?
    @ObservationIgnored private var panel: NSPanel?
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
    @ObservationIgnored var showsMirror = true
    @ObservationIgnored var patience = 8.0

    init() {}

    func start() {
        guard stage == .idle else { return }
        stage = .opening
        turn += 1
        let mine = turn
        Task {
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
                if showsMirror { show(found.mirror()) }
                began = Date()
                stage = .recording
                found.record(to: session.screenURL) { trouble in Task { @MainActor in await self.close(mine, trouble) } }
            } catch {
                if let lens { leave(lens) }
                guard mine == turn else { return }
                stage = .idle
                answer(nil)
                tell("The camera take did not start", error.localizedDescription)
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
        panel?.orderOut(nil)
        panel = nil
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

    private func show(_ mirror: CALayer?) {
        guard let mirror else { return }
        let panel = NSPanel(
            contentRect: CGRect(x: 0, y: 0, width: 220, height: 268), styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.level = .floating
        panel.isMovableByWindowBackground = true
        panel.isReleasedWhenClosed = false
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        mirror.frame = CGRect(x: 0, y: 0, width: 200, height: 200)
        panel.contentView = NSHostingView(rootView: CameraMirror(mirror: mirror))
        if let area = NSScreen.main?.visibleFrame { panel.setFrameOrigin(NSPoint(x: area.midX - 110, y: area.minY + 28)) }
        panel.orderFrontRegardless()
        self.panel = panel
    }
}

/// The real camera.
nonisolated final class Lens: NSObject, CameraLens, AVCaptureFileOutputRecordingDelegate, @unchecked Sendable {
    private let camera: AVCaptureDevice, mic: AVCaptureDevice
    private let capture = AVCaptureSession(), output = AVCaptureMovieFileOutput()
    @MainActor private var glass: AVCaptureVideoPreviewLayer?
    @MainActor private var ended: (@Sendable (String?) -> Void)?
    @MainActor private var started = false, stopped = false

    init(camera: AVCaptureDevice, mic: AVCaptureDevice) {
        self.camera = camera
        self.mic = mic
    }

    @MainActor static func find() async throws -> any CameraLens {
        guard await AVCaptureDevice.requestAccess(for: .video), await AVCaptureDevice.requestAccess(for: .audio) else {
            throw CutError("Gibbon needs the camera and the microphone. Allow both in System Settings, Privacy & Security.")
        }
        OneKey.useAMicrophone()
        guard
            let camera = RecordingDeviceCatalog.camera(withID: GibbonPreferences.recordingCameraDeviceID) ?? AVCaptureDevice.default(for: .video),
            let mic = RecordingDeviceCatalog.microphone(withID: GibbonPreferences.recordingMicrophoneDeviceID)
        else { throw CutError("No camera or microphone was found.") }
        return Lens(camera: camera, mic: mic)
    }

    func open() throws {
        capture.beginConfiguration()
        do {
            capture.sessionPreset = .high
            for device in [camera, mic] {
                let input = try AVCaptureDeviceInput(device: device)
                guard capture.canAddInput(input) else { throw CutError("\(device.localizedName) is busy in another app.") }
                capture.addInput(input)
            }
            guard capture.canAddOutput(output) else { throw CutError("The camera could not start.") }
            capture.addOutput(output)
            // A crash or a pulled cable then costs two seconds at most.
            output.movieFragmentInterval = CMTime(seconds: 2, preferredTimescale: 600)
        } catch {
            capture.commitConfiguration()
            throw error
        }
        capture.commitConfiguration()
        camera.startWide(capture)
        guard capture.isRunning else { throw CutError("\(camera.localizedName) did not start. Unplug it, plug it back in, and try again.") }
    }
    func close() { if capture.isRunning { capture.stopRunning() } }

    @MainActor func mirror() -> CALayer? {
        let glass = AVCaptureVideoPreviewLayer(session: capture)
        glass.videoGravity = .resizeAspectFill
        if let link = glass.connection, link.isVideoMirroringSupported {
            link.automaticallyAdjustsVideoMirroring = false
            link.isVideoMirrored = true
        }
        self.glass = glass
        return glass
    }
    @MainActor func letGo() {
        glass?.session = nil
        glass = nil
    }

    @MainActor func record(to url: URL, ended: @escaping @Sendable (String?) -> Void) {
        self.ended = ended
        output.startRecording(to: url, recordingDelegate: self)
    }
    @MainActor func stop() {
        stopped = true
        // Stopped before the first frame: `didStart` below stops it the moment it can be stopped.
        if started { output.stopRecording() }
    }
    func fileOutput(_ output: AVCaptureFileOutput, didStartRecordingTo url: URL, from connections: [AVCaptureConnection]) {
        Task { @MainActor in
            started = true
            if stopped { output.stopRecording() }
        }
    }
    func fileOutput(_ output: AVCaptureFileOutput, didFinishRecordingTo url: URL, from connections: [AVCaptureConnection], error: (any Error)?) {
        let trouble = error?.localizedDescription
        Task { @MainActor in
            ended?(trouble)
            ended = nil
        }
    }
}

private struct CameraMirror: View {
    let mirror: CALayer
    var body: some View {
        VStack(spacing: 10) {
            CameraPicture(mirror: mirror).frame(width: 200, height: 200).clipShape(.circle).overlay {
                Circle().strokeBorder(.white.opacity(0.35), lineWidth: 1)
            }
            HStack(spacing: 10) {
                TimelineView(.periodic(from: .now, by: 1)) { now in
                    let s = max(0, Int(now.date.timeIntervalSince(CameraTake.shared.began)))
                    Text(String(format: "%d:%02d", s / 60, s % 60)).monospacedDigit().font(.system(size: 14, weight: .medium)).foregroundStyle(.white)
                }
                Button("Stop", systemImage: "stop.fill") { CameraTake.shared.stop() }.buttonStyle(GlassKey(main: true))
            }
            .padding(.leading, 14).padding(5).background(.black, in: .rect(cornerRadius: 12))
        }
    }
}

private struct CameraPicture: NSViewRepresentable {
    let mirror: CALayer
    func makeNSView(context: Context) -> NSView {
        let view = NSView()
        view.wantsLayer = true
        view.layer = mirror
        return view
    }
    func updateNSView(_ view: NSView, context: Context) {}
}
