//
//  CameraRecordingManager.swift
//  Gibbon
//
//  Captures the webcam alongside a screen recording. The camera is written
//  to its own camera.mov inside the recording session (never burned into
//  the screen video) so the studio editor can restyle, reposition, or drop
//  the bubble in post. A floating circular preview shows the user what the
//  camera sees while recording; the preview panel is excluded from capture.
//
//  Sync: AVCaptureSession stamps buffers with the same host clock
//  ScreenCaptureKit uses, so the first camera frame's PTS minus the screen
//  writer's session start gives an exact timeline offset for the editor.
//

import AppKit
import AVFoundation
@preconcurrency import CoreMedia
import Observation

nonisolated struct CameraRecordingResult: Sendable {
    /// Host-clock seconds of the first written camera frame.
    let firstFrameUptime: TimeInterval
    let pixelWidth: Int
    let pixelHeight: Int
}

nonisolated enum RecordingDeviceCatalog {
    static func cameras() -> [AVCaptureDevice] {
        AVCaptureDevice.DiscoverySession(
            deviceTypes: [.builtInWideAngleCamera, .external, .continuityCamera],
            mediaType: .video,
            position: .unspecified
        ).devices
    }

    static func microphones() -> [AVCaptureDevice] {
        AVCaptureDevice.DiscoverySession(
            deviceTypes: [.microphone],
            mediaType: .audio,
            position: .unspecified
        ).devices.filter { !hiddenMicrophoneNames.contains($0.localizedName) }
    }

    /// Virtual devices that are never a voice to record: Zoom's loopback
    /// carries the meeting's audio, not a microphone.
    private static let hiddenMicrophoneNames: Set<String> = ["ZoomAudioDevice", "Zoom Audio Device"]

    static func camera(withID uniqueID: String) -> AVCaptureDevice? {
        guard !uniqueID.isEmpty else { return nil }
        return cameras().first { $0.uniqueID == uniqueID }
    }

    static func microphone(withID uniqueID: String) -> AVCaptureDevice? {
        guard !uniqueID.isEmpty else { return nil }
        return microphones().first { $0.uniqueID == uniqueID }
    }
}

extension AVCaptureDevice {
    /// Full HD if the camera has it, else the biggest wide picture up to that. Some cameras, the Insta360 Link and
    /// newer Macs among them, also offer tall ones, and the "high" preset is happy to pick those.
    nonisolated static func widest(_ sizes: [(width: Int, height: Int)]) -> Int? {
        let wide = sizes.indices.filter { sizes[$0].width > sizes[$0].height }
        let fits = wide.filter { sizes[$0].width <= 1920 && sizes[$0].height <= 1080 }
        func area(_ i: Int) -> Int { sizes[i].width * sizes[i].height }
        return fits.max { area($0) < area($1) } ?? wide.min { area($0) < area($1) }
    }

    nonisolated var widest: AVCaptureDevice.Format? {
        Self.widest(formats.map { CMVideoFormatDescriptionGetDimensions($0.formatDescription) }.map { (Int($0.width), Int($0.height)) }).map { formats[$0] }
    }

    /// Starts the session on a wide picture. The lock is held until it runs, or the session would choose again.
    nonisolated func startWide(_ session: AVCaptureSession) { goWide { session.startRunning() } }

    /// Wide, at 30 frames a second when the camera can. `then` runs before the lock is let go.
    nonisolated func goWide(_ then: () -> Void = {}) {
        guard let format = widest, (try? lockForConfiguration()) != nil else { return then() }
        defer { unlockForConfiguration() }
        activeFormat = format
        if let rate = format.videoSupportedFrameRateRanges.first(where: { $0.minFrameRate < 30.5 && $0.maxFrameRate > 29.5 }) {
            // A camera with fixed speeds only takes its own exact number back.
            let frame = rate.maxFrameRate < 30.5 ? rate.minFrameDuration : CMTime(value: 1, timescale: 30)
            activeVideoMinFrameDuration = frame
            activeVideoMaxFrameDuration = frame
        }
        then()
    }
}

@MainActor @Observable
final class CameraRecordingManager {
    static let shared = CameraRecordingManager()

    @ObservationIgnored private let engine = CameraCaptureEngine()
    @ObservationIgnored private var previewPanel: NSPanel?
    /// The live picture while it is in the recorder card. Nil while it floats in its own bubble.
    private(set) var mirror: CALayer?
    /// Before a recording you see yourself in the card. During one, in a bubble.
    @ObservationIgnored private var floats = true
    private var activePreviewDisplayID: CGDirectDisplayID?
    private(set) var isRunning = false
    /// True once frames are actually being written to a `camera.mov`, as
    /// opposed to just warming the sensor for the floating preview.
    private(set) var isWriting = false
    private var activeDeviceID: String?
    /// The one in-flight session start. Overlapping `startPreview` calls wait
    /// for it instead of adding a second input to the same capture session.
    private var startTask: Task<Bool, Never>?
    /// Bumped whenever a stop or cancel must outrun an in-flight start; a
    /// start that finds it changed tears down whatever it brought up.
    private var generation = 0
    /// True while `start(outputURL:...)` is bringing the camera up for a
    /// recording, as opposed to a picker-owned warm preview.
    private var isStartingRecording = false

    private init() {}

    /// Starts the capture session and shows the floating preview, without
    /// writing anything to disk yet. Call this as soon as the camera is
    /// enabled in the pre-record picker (or whenever it's re-shown with the
    /// camera already on) so the sensor's exposure/white-balance ramp - the
    /// visible fade-in macOS shows whenever a capture session starts cold -
    /// finishes before "Start Recording", instead of showing up live and at
    /// the start of the recorded footage.
    @discardableResult
    func startPreview(deviceID: String, displayID: CGDirectDisplayID?, floating: Bool = true) async -> Bool {
        while true {
            while let inflight = startTask {
                _ = await inflight.value
            }
            guard !isWriting else { return true }
            floats = floating
            guard isRunning else { break }
            if activeDeviceID == deviceID {
                showPreview(displayID: displayID)
                return true
            }
            await teardownPreview()
        }
        guard let device = RecordingDeviceCatalog.camera(withID: deviceID) else { return false }

        let startGeneration = generation
        let task = Task { [self] () -> Bool in
            let started = await bringUpSession(
                device: device,
                deviceID: deviceID,
                displayID: displayID,
                generation: startGeneration
            )
            startTask = nil
            return started
        }
        startTask = task
        return await task.value
    }

    private func bringUpSession(
        device: AVCaptureDevice,
        deviceID: String,
        displayID: CGDirectDisplayID?,
        generation startGeneration: Int
    ) async -> Bool {
        let authorized = await AVCaptureDevice.requestAccess(for: .video)
        guard authorized, startGeneration == generation else { return false }

        do {
            try await engine.startSession(device: device)
        } catch {
            print("Camera preview failed to start: \(error)")
            return false
        }

        guard startGeneration == generation else {
            // Stopped or cancelled while the session was coming up.
            await engine.stopSessionOnly()
            return false
        }

        isRunning = true
        activeDeviceID = deviceID
        showPreview(displayID: displayID)
        return true
    }

    /// Tears down a warm preview that never turned into a recording - the
    /// camera was toggled off, or the pre-record picker was dismissed
    /// without starting. No-op while an actual recording is using the camera.
    func stopPreview() async {
        if let inflight = startTask, !isWriting {
            generation += 1
            _ = await inflight.value
        }
        guard isRunning, !isWriting else { return }
        await teardownPreview()
    }

    private func teardownPreview() async {
        isRunning = false
        activeDeviceID = nil
        hidePreview()
        await engine.stopSessionOnly()
    }

    /// Starts writing camera frames to `outputURL`. Reuses an already-warm
    /// preview session for the same device when one is running - so
    /// recording never re-triggers the startup ramp - otherwise it starts a
    /// fresh session (e.g. a recording started without the picker bar).
    /// Returns false (without throwing) when the camera can't start -
    /// a missing device or denied permission should never abort the
    /// screen recording itself.
    func start(outputURL: URL, deviceID: String, displayID: CGDirectDisplayID?) async -> Bool {
        guard !isWriting else { return true }

        isStartingRecording = true
        defer { isStartingRecording = false }
        let startGeneration = generation

        if !isRunning || activeDeviceID != deviceID {
            guard await startPreview(deviceID: deviceID, displayID: displayID) else { return false }
        } else {
            floats = true
            showPreview(displayID: displayID)
        }
        // A stop or cancel that landed meanwhile has already torn the camera down.
        guard startGeneration == generation else { return false }

        do {
            try await engine.beginWriting(outputURL: outputURL)
        } catch {
            print("Camera recording failed to start: \(error)")
            await teardownPreview()
            return false
        }

        guard startGeneration == generation else {
            // Stopped while the writer was being set up; discard it unless a
            // newer owner has taken the engine over.
            if !isRunning, !isWriting, startTask == nil {
                await engine.cancel()
            }
            return false
        }

        isWriting = true
        return true
    }

    func pause() {
        guard isWriting else { return }
        engine.pause()
    }

    func resume() {
        guard isWriting else { return }
        engine.resume()
    }

    func stop() async -> CameraRecordingResult? {
        guard isWriting else {
            // A stop that lands while the recording is still bringing the
            // camera up must not leave it running. A picker's warm preview
            // (no recording involved) is left alone.
            if isStartingRecording {
                await cancel()
            }
            return nil
        }
        isRunning = false
        isWriting = false
        activeDeviceID = nil
        hidePreview()
        return await engine.finish()
    }

    func cancel() async {
        if isStartingRecording {
            generation += 1
            if let inflight = startTask {
                _ = await inflight.value
            }
        }
        guard isRunning else { return }
        isRunning = false
        isWriting = false
        activeDeviceID = nil
        hidePreview()
        await engine.cancel()
    }

    private func showPreview(displayID: CGDirectDisplayID?) {
        guard floats else {
            if mirror == nil {
                hidePreview()
                mirror = engine.picture()
            }
            return
        }
        // Already showing in the right place: the session (and its exposure)
        // is untouched, so recreating the panel here would only cost a
        // pointless layer swap.
        if previewPanel != nil, activePreviewDisplayID == displayID {
            return
        }
        hidePreview()

        let diameter: CGFloat = 160
        let screen = ActiveDisplayResolver.screen(for: displayID) ?? NSScreen.main
        let visibleFrame = screen?.visibleFrame ?? CGRect(x: 0, y: 0, width: 800, height: 600)
        let origin = CGPoint(
            x: visibleFrame.maxX - diameter - 24,
            y: visibleFrame.minY + 24
        )

        let panel = NSPanel(
            contentRect: CGRect(origin: origin, size: CGSize(width: diameter, height: diameter)),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        panel.backgroundColor = .clear
        panel.isOpaque = false
        panel.hasShadow = true
        panel.hidesOnDeactivate = false
        panel.isFloatingPanel = true
        panel.isReleasedWhenClosed = false
        panel.level = .floating
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        panel.isMovableByWindowBackground = true
        PreviewWindowCaptureExclusion.shared.register(window: panel)

        let container = NSView(frame: CGRect(origin: .zero, size: CGSize(width: diameter, height: diameter)))
        container.wantsLayer = true
        container.layer?.cornerRadius = diameter / 2
        container.layer?.masksToBounds = true
        container.layer?.backgroundColor = NSColor.black.cgColor
        container.layer?.borderColor = NSColor.white.withAlphaComponent(0.35).cgColor
        container.layer?.borderWidth = 1

        let picture = engine.picture()
        picture.frame = container.bounds
        picture.sublayers?.forEach {
            $0.bounds = container.bounds
            $0.position = CGPoint(x: container.bounds.midX, y: container.bounds.midY)
        }
        container.layer?.addSublayer(picture)

        panel.contentView = container
        panel.orderFrontRegardless()
        previewPanel = panel
        activePreviewDisplayID = displayID
    }

    private func hidePreview() {
        mirror = nil
        previewPanel?.orderOut(nil)
        previewPanel = nil
        activePreviewDisplayID = nil
    }
}

// MARK: - Capture engine

nonisolated private final class CameraCaptureEngine: NSObject, AVCaptureVideoDataOutputSampleBufferDelegate, @unchecked Sendable {
    private let session = AVCaptureSession()
    private let sessionQueue = DispatchQueue(label: "ai.sloosh.gibbon.camera.session", qos: .userInitiated)
    private let videoQueue = DispatchQueue(label: "ai.sloosh.gibbon.camera.video", qos: .userInitiated)
    private let writer = CameraMovieWriter()
    private var input: AVCaptureDeviceInput?
    private var output: AVCaptureVideoDataOutput?
    private var activeDevice: AVCaptureDevice?

    /// Starts the capture session only - no movie is written yet. Frames
    /// reach `captureOutput` immediately (for the live preview layer), but
    /// `CameraMovieWriter.writeVideoSample` silently no-ops until
    /// `beginWriting` has run, since it has no asset writer to append to.
    func startSession(device: AVCaptureDevice) async throws {
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            sessionQueue.async { [self] in
                do {
                    try configureSession(device: device)
                    activeDevice = device
                    device.startWide(session)
                    continuation.resume()
                } catch {
                    teardownSession()
                    continuation.resume(throwing: error)
                }
            }
        }
    }

    /// Sets up the movie writer for the already-running session so its
    /// frames start landing on disk.
    func beginWriting(outputURL: URL) async throws {
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            sessionQueue.async { [self] in
                guard let activeDevice else {
                    continuation.resume(throwing: CocoaError(.fileWriteUnknown))
                    return
                }
                do {
                    let dimensions = CMVideoFormatDescriptionGetDimensions(activeDevice.activeFormat.formatDescription)
                    try writer.setup(
                        outputURL: outputURL,
                        width: Int(dimensions.width),
                        height: Int(dimensions.height)
                    )
                    continuation.resume()
                } catch {
                    continuation.resume(throwing: error)
                }
            }
        }
    }

    func pause() {
        writer.pause()
    }

    func resume() {
        writer.resume()
    }

    func finish() async -> CameraRecordingResult? {
        await stopSession()
        return await writer.finish()
    }

    func cancel() async {
        await stopSession()
        await writer.cancel()
    }

    /// Tears the session down without ever having written a movie - the
    /// warm preview was toggled off or dismissed before recording began.
    func stopSessionOnly() async {
        await stopSession()
    }

    /// Painted from the frames themselves. Apple's own preview layer can turn a wide camera tall when it is attached; see Lens.swift.
    private let glass = AVSampleBufferDisplayLayer()
    @MainActor func picture() -> CALayer {
        let room = CALayer()
        glass.videoGravity = .resizeAspectFill
        room.addSublayer(glass)
        return room
    }

    private func configureSession(device: AVCaptureDevice) throws {
        session.beginConfiguration()
        defer { session.commitConfiguration() }

        session.sessionPreset = .high

        let input = try AVCaptureDeviceInput(device: device)
        guard session.canAddInput(input) else {
            throw CocoaError(.featureUnsupported)
        }
        session.addInput(input)
        self.input = input

        let output = AVCaptureVideoDataOutput()
        output.videoSettings = [
            kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA
        ]
        output.alwaysDiscardsLateVideoFrames = true
        output.setSampleBufferDelegate(self, queue: videoQueue)
        guard session.canAddOutput(output) else {
            throw CocoaError(.featureUnsupported)
        }
        session.addOutput(output)
        self.output = output

        // Mirror the recorded video so it matches the on-screen preview -
        // the FaceTime convention users expect from a talking-head bubble.
        if let connection = output.connection(with: .video), connection.isVideoMirroringSupported {
            connection.automaticallyAdjustsVideoMirroring = false
            connection.isVideoMirrored = true
        }
    }

    private func stopSession() async {
        await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
            sessionQueue.async { [self] in
                teardownSession()
                continuation.resume()
            }
        }
    }

    private func teardownSession() {
        if session.isRunning {
            session.stopRunning()
        }
        session.beginConfiguration()
        if let input {
            session.removeInput(input)
        }
        if let output {
            session.removeOutput(output)
        }
        session.commitConfiguration()
        input = nil
        output = nil
        activeDevice = nil
    }

    func captureOutput(
        _ output: AVCaptureOutput,
        didOutput sampleBuffer: CMSampleBuffer,
        from connection: AVCaptureConnection
    ) {
        writer.writeVideoSample(sampleBuffer)
        glass.paint(sampleBuffer)
    }
}

extension AVSampleBufferDisplayLayer {
    /// Shows this frame now, whatever its time says.
    nonisolated func paint(_ sample: CMSampleBuffer) {
        guard let pixels = CMSampleBufferGetImageBuffer(sample), let format = CMSampleBufferGetFormatDescription(sample) else { return }
        var timing = CMSampleTimingInfo(duration: .invalid, presentationTimeStamp: CMSampleBufferGetPresentationTimeStamp(sample), decodeTimeStamp: .invalid)
        var copy: CMSampleBuffer?
        CMSampleBufferCreateReadyWithImageBuffer(allocator: nil, imageBuffer: pixels, formatDescription: format, sampleTiming: &timing, sampleBufferOut: &copy)
        guard let copy, let notes = CMSampleBufferGetSampleAttachmentsArray(copy, createIfNecessary: true) as? [NSMutableDictionary] else { return }
        notes.first?[kCMSampleAttachmentKey_DisplayImmediately] = true
        let renderer = sampleBufferRenderer
        if renderer.status == .failed { renderer.flush() }
        if renderer.isReadyForMoreMediaData { renderer.enqueue(copy) }
    }
}

// MARK: - Camera movie writer

nonisolated final class CameraMovieWriter: @unchecked Sendable {
    private let writingQueue = DispatchQueue(label: "ai.sloosh.gibbon.camera.writer", qos: .userInitiated)
    private var assetWriter: AVAssetWriter?
    private var videoInput: AVAssetWriterInput?
    private var outputURL: URL?
    private var isSessionStarted = false
    private var sessionStartTime: CMTime?
    private var isPaused = false
    private var pauseStartTime: CMTime?
    private var totalPauseDuration: CMTime = .zero
    private var needsPauseDurationUpdate = false
    private var pixelWidth = 0
    private var pixelHeight = 0
    /// Set when the asset writer enters the failed state (disk full, encoder
    /// error). Frames after that are dropped, so the error is recorded here
    /// and logged once instead of vanishing.
    private var failureError: Error?
    /// Seconds of footage successfully appended so far.
    private var writtenDuration: TimeInterval = 0

    func setup(outputURL: URL, width: Int, height: Int) throws {
        try? FileManager.default.removeItem(at: outputURL)

        let writer = try AVAssetWriter(outputURL: outputURL, fileType: .mov)
        // Fragmented movie: a crash mid-recording still leaves a playable file.
        writer.movieFragmentInterval = CMTime(seconds: 2, preferredTimescale: 600)

        let videoSettings: [String: Any] = [
            AVVideoCodecKey: AVVideoCodecType.hevc,
            AVVideoWidthKey: width,
            AVVideoHeightKey: height,
            AVVideoCompressionPropertiesKey: [
                AVVideoAverageBitRateKey: max(6_000_000, width * height * 6),
                AVVideoExpectedSourceFrameRateKey: 30
            ] as [String: Any]
        ]
        let input = AVAssetWriterInput(mediaType: .video, outputSettings: videoSettings)
        input.expectsMediaDataInRealTime = true
        writer.add(input)

        guard writer.startWriting() else {
            throw writer.error ?? CocoaError(.fileWriteUnknown)
        }

        writingQueue.sync {
            assetWriter = writer
            videoInput = input
            self.outputURL = outputURL
            isSessionStarted = false
            sessionStartTime = nil
            isPaused = false
            pauseStartTime = nil
            totalPauseDuration = .zero
            needsPauseDurationUpdate = false
            pixelWidth = width
            pixelHeight = height
            failureError = nil
            writtenDuration = 0
        }
    }

    func pause() {
        writingQueue.async { [weak self] in
            guard let self, !isPaused else { return }
            isPaused = true
            // Counted from the first frame left out. Counting from the last one kept gave the first frame
            // after the pause the same time as that one, which ends the file. A pause straight after
            // another, with no frame between, is one long pause.
            if !needsPauseDurationUpdate { pauseStartTime = nil }
        }
    }

    func resume() {
        writingQueue.async { [weak self] in
            guard let self, isPaused else { return }
            isPaused = false
            needsPauseDurationUpdate = true
        }
    }

    func writeVideoSample(_ sampleBuffer: CMSampleBuffer) {
        let sendable = SendableCameraSampleBuffer(sampleBuffer)
        // Bound retained camera buffers for the same reason as the screen
        // writer: capture should shed frames under encoder pressure instead
        // of growing an unbounded queue until the process is killed.
        writingQueue.sync { [weak self] in
            autoreleasepool {
                guard let self,
                      let assetWriter = self.assetWriter,
                      let videoInput = self.videoInput else {
                    return
                }
                guard self.noteHealth(of: assetWriter) else { return }

                let sampleBuffer = sendable.sampleBuffer
                let time = CMSampleBufferGetPresentationTimeStamp(sampleBuffer)

                if self.isPaused {
                    if self.pauseStartTime == nil {
                        self.pauseStartTime = time
                    }
                    return
                }

                if self.needsPauseDurationUpdate {
                    if let pauseStartTime = self.pauseStartTime {
                        self.totalPauseDuration = CMTimeAdd(
                            self.totalPauseDuration,
                            CMTimeSubtract(time, pauseStartTime)
                        )
                        self.pauseStartTime = nil
                    }
                    self.needsPauseDurationUpdate = false
                }

                if !self.isSessionStarted {
                    self.sessionStartTime = time
                    assetWriter.startSession(atSourceTime: .zero)
                    self.isSessionStarted = true
                }

                var adjusted = time
                if let sessionStartTime = self.sessionStartTime {
                    adjusted = CMTimeSubtract(adjusted, sessionStartTime)
                }
                if self.totalPauseDuration > .zero {
                    adjusted = CMTimeSubtract(adjusted, self.totalPauseDuration)
                }
                guard adjusted >= .zero,
                      videoInput.isReadyForMoreMediaData,
                      let retimed = Self.retime(sampleBuffer, to: adjusted) else {
                    return
                }
                if videoInput.append(retimed) {
                    self.writtenDuration = adjusted.seconds
                } else {
                    _ = self.noteHealth(of: assetWriter)
                }
            }
        }
    }

    /// Returns false once the asset writer is no longer accepting frames,
    /// recording why (once) when it failed.
    private func noteHealth(of assetWriter: AVAssetWriter) -> Bool {
        guard assetWriter.status == .writing else {
            if assetWriter.status == .failed, failureError == nil {
                let error = assetWriter.error ?? CocoaError(.fileWriteUnknown)
                failureError = error
                NSLog("[Gibbon] Camera recording stopped writing: \(error)")
            }
            return false
        }
        return true
    }

    func finish() async -> CameraRecordingResult? {
        await withCheckedContinuation { continuation in
            writingQueue.async { [weak self] in
                guard let self, let assetWriter = self.assetWriter else {
                    continuation.resume(returning: nil)
                    return
                }

                // A writer that failed mid-recording leaves a fragmented movie
                // that is playable up to the last fragment; keep it, like the
                // screen writer does, once at least one fragment can exist.
                if self.isSessionStarted,
                   assetWriter.status == .failed,
                   self.writtenDuration > assetWriter.movieFragmentInterval.seconds,
                   let sessionStartTime = self.sessionStartTime {
                    let kept = CameraRecordingResult(
                        firstFrameUptime: sessionStartTime.seconds,
                        pixelWidth: self.pixelWidth,
                        pixelHeight: self.pixelHeight
                    )
                    self.reset()
                    continuation.resume(returning: kept)
                    return
                }

                guard self.isSessionStarted, assetWriter.status == .writing else {
                    // No frame was ever written (or the writer already
                    // failed): there is no session to close, so drop the
                    // empty movie instead of finishing it.
                    if assetWriter.status == .writing {
                        assetWriter.cancelWriting()
                    }
                    if let outputURL = self.outputURL {
                        try? FileManager.default.removeItem(at: outputURL)
                    }
                    self.reset()
                    continuation.resume(returning: nil)
                    return
                }

                let result: CameraRecordingResult? = self.sessionStartTime.map {
                    CameraRecordingResult(
                        firstFrameUptime: $0.seconds,
                        pixelWidth: self.pixelWidth,
                        pixelHeight: self.pixelHeight
                    )
                }

                self.videoInput?.markAsFinished()
                assetWriter.finishWriting {
                    let succeeded = assetWriter.status == .completed
                    if !succeeded, let outputURL = self.outputURL {
                        try? FileManager.default.removeItem(at: outputURL)
                    }
                    self.reset()
                    continuation.resume(returning: succeeded ? result : nil)
                }
            }
        }
    }

    func cancel() async {
        await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
            writingQueue.async { [weak self] in
                guard let self else {
                    continuation.resume()
                    return
                }
                assetWriter?.cancelWriting()
                if let outputURL {
                    try? FileManager.default.removeItem(at: outputURL)
                }
                reset()
                continuation.resume()
            }
        }
    }

    private func reset() {
        assetWriter = nil
        videoInput = nil
        outputURL = nil
        isSessionStarted = false
        sessionStartTime = nil
        isPaused = false
        pauseStartTime = nil
        totalPauseDuration = .zero
        needsPauseDurationUpdate = false
        failureError = nil
        writtenDuration = 0
    }

    private static func retime(_ sampleBuffer: CMSampleBuffer, to newPTS: CMTime) -> CMSampleBuffer? {
        var timing = CMSampleTimingInfo(
            duration: CMSampleBufferGetDuration(sampleBuffer),
            presentationTimeStamp: newPTS,
            decodeTimeStamp: .invalid
        )
        var newBuffer: CMSampleBuffer?
        let status = CMSampleBufferCreateCopyWithNewTiming(
            allocator: kCFAllocatorDefault,
            sampleBuffer: sampleBuffer,
            sampleTimingEntryCount: 1,
            sampleTimingArray: &timing,
            sampleBufferOut: &newBuffer
        )
        return status == noErr ? newBuffer : nil
    }
}

nonisolated private struct SendableCameraSampleBuffer: @unchecked Sendable {
    let sampleBuffer: CMSampleBuffer

    init(_ sampleBuffer: CMSampleBuffer) {
        self.sampleBuffer = sampleBuffer
    }
}
