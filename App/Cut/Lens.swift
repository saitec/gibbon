//  Lens.swift
//  The real camera and microphone, written to one movie from the first frame.
//
//  Two things here look like extra work and are not. Apple's own movie file output waited over four seconds before it wrote
//  anything, so the start of every take was lost. And Apple's preview layer makes the camera choose its format again when it is
//  attached, which is how a wide camera turned tall. So Gibbon writes the file, and paints the mirror, from the frames it gets.

import AVFoundation
import AppKit

nonisolated final class Lens: NSObject, CameraLens, AVCaptureVideoDataOutputSampleBufferDelegate, AVCaptureAudioDataOutputSampleBufferDelegate, @unchecked Sendable {
    private let camera: AVCaptureDevice, mic: AVCaptureDevice
    private let capture = AVCaptureSession()
    private let pictures = AVCaptureVideoDataOutput(), sounds = AVCaptureAudioDataOutput()
    private let queue = DispatchQueue(label: "ai.sloosh.gibbon.lens", qos: .userInitiated)
    private let glass = AVSampleBufferDisplayLayer()
    private var watchers: [NSObjectProtocol] = []

    // Only touched on `queue`.
    private var writer: AVAssetWriter?, video: AVAssetWriterInput?, audio: AVAssetWriterInput?
    private var url: URL?, ended: (@Sendable (String?) -> Void)?
    private let awake = DispatchSemaphore(value: 0)
    private var seen = false
    private var begun = false, showing = false, turns = 0, early: [CMSampleBuffer] = []
    private var held = false, joins = false, shift = CMTime.zero, latest = CMTime.zero

    /// Tests listen in here.
    nonisolated(unsafe) static var log: (@Sendable (String) -> Void)?

    init(camera: AVCaptureDevice, mic: AVCaptureDevice) {
        self.camera = camera
        self.mic = mic
    }

    @MainActor static func find() async throws -> any CameraLens {
        guard await AVCaptureDevice.requestAccess(for: .video), await AVCaptureDevice.requestAccess(for: .audio) else {
            throw CutError("Gibbon needs the camera and the microphone. Allow both in System Settings, Privacy & Security.")
        }
        guard
            let camera = RecordingDeviceCatalog.camera(withID: GibbonPreferences.recordingCameraDeviceID) ?? AVCaptureDevice.default(for: .video),
            let mic = OneKey.microphone()
        else { throw CutError("No camera or microphone was found.") }
        return Lens(camera: camera, mic: mic)
    }

    // MARK: Opening and closing

    func open() throws {
        capture.beginConfiguration()
        do {
            capture.sessionPreset = .high
            for device in [camera, mic] {
                let input = try AVCaptureDeviceInput(device: device)
                guard capture.canAddInput(input) else { throw CutError("\(device.localizedName) is busy in another app.") }
                capture.addInput(input)
            }
            pictures.videoSettings = [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_420YpCbCr8BiPlanarVideoRange]
            pictures.alwaysDiscardsLateVideoFrames = false
            for output in [pictures, sounds] as [AVCaptureOutput] {
                guard capture.canAddOutput(output) else { throw CutError("The camera could not start.") }
                capture.addOutput(output)
            }
            pictures.setSampleBufferDelegate(self, queue: queue)
            sounds.setSampleBufferDelegate(self, queue: queue)
        } catch {
            capture.commitConfiguration()
            throw error
        }
        capture.commitConfiguration()
        camera.startWide(capture)
        guard capture.isRunning else { throw CutError("\(camera.localizedName) did not start. Unplug it, plug it back in, and try again.") }
        // A cold camera says it is running a good second before it sends a picture. Nobody should start talking to that.
        guard awake.wait(timeout: .now() + 8) == .success else {
            capture.stopRunning()
            throw CutError("\(camera.localizedName) sends no picture. Check that no other app is using it, or unplug it and plug it back in.")
        }
        let center = NotificationCenter.default
        watchers = [
            center.addObserver(forName: AVCaptureSession.runtimeErrorNotification, object: capture, queue: nil) { [weak self] note in
                let error = note.userInfo?[AVCaptureSessionErrorKey] as? any Error
                self?.finish(error?.localizedDescription ?? "The camera stopped by itself.")
            },
            center.addObserver(forName: AVCaptureDevice.wasDisconnectedNotification, object: camera, queue: nil) { [weak self] _ in
                self?.finish("The camera was unplugged.")
            },
        ]
    }

    func close() {
        watchers.forEach { NotificationCenter.default.removeObserver($0) }
        watchers = []
        if capture.isRunning { capture.stopRunning() }
    }

    // MARK: The mirror

    @MainActor func mirror() -> CALayer? {
        let frame = CALayer()
        glass.videoGravity = .resizeAspectFill
        glass.frame = CGRect(x: 0, y: 0, width: 200, height: 200)
        glass.setAffineTransform(CGAffineTransform(scaleX: -1, y: 1))
        frame.addSublayer(glass)
        queue.async { self.showing = true }
        return frame
    }
    @MainActor func letGo() { queue.async { self.showing = false } }

    // MARK: Recording

    @MainActor func record(to url: URL, ended: @escaping @Sendable (String?) -> Void) {
        queue.async {
            Self.log?("asked to record")
            self.url = url
            self.ended = ended
        }
    }
    @MainActor func stop() { finish(nil) }

    private func finish(_ trouble: String?) {
        queue.async { [self] in
            guard let ended else { return }
            self.ended = nil
            guard let writer, begun else { return ended(trouble ?? "The camera sent no picture. Check that no other app is using it, then try again.") }
            self.writer = nil
            video?.markAsFinished()
            audio?.markAsFinished()
            nonisolated(unsafe) let last = writer
            last.finishWriting { ended(trouble ?? last.error?.localizedDescription) }
        }
    }

    func captureOutput(_ output: AVCaptureOutput, didOutput sample: CMSampleBuffer, from connection: AVCaptureConnection) {
        guard CMSampleBufferDataIsReady(sample) else { return }
        guard output === pictures else { return hear(sample) }
        guard let size = CMSampleBufferGetFormatDescription(sample).map(CMVideoFormatDescriptionGetDimensions) else { return }
        // Something turned the camera since it opened. Turn it back, and leave the odd frame out.
        if size.height > size.width, !begun, turns < 3, camera.widest != nil {
            turns += 1
            return camera.goWide()
        }
        if !seen {
            seen = true
            awake.signal()
        }
        if ended != nil {
            do { try see(sample, size) } catch { finish(error.localizedDescription) }
        }
        if showing { glass.paint(sample) }
    }

    private func see(_ sample: CMSampleBuffer, _ size: CMVideoDimensions) throws {
        let at = CMSampleBufferGetPresentationTimeStamp(sample)
        if writer == nil {
            guard let url else { return }
            let new = try AVAssetWriter(outputURL: url, fileType: .mov)
            // A crash or a pulled cable then costs two seconds at most.
            new.movieFragmentInterval = CMTime(seconds: 2, preferredTimescale: 600)
            let picture = AVAssetWriterInput(
                mediaType: .video,
                outputSettings: [
                    AVVideoCodecKey: AVVideoCodecType.hevc, AVVideoWidthKey: Int(size.width), AVVideoHeightKey: Int(size.height),
                    AVVideoCompressionPropertiesKey: [
                        AVVideoAverageBitRateKey: max(8_000_000, Int(size.width) * Int(size.height) * 7), AVVideoExpectedSourceFrameRateKey: 30,
                    ],
                ])
            let sound = AVAssetWriterInput(
                mediaType: .audio,
                outputSettings: [AVFormatIDKey: kAudioFormatMPEG4AAC, AVSampleRateKey: 48000, AVNumberOfChannelsKey: 1, AVEncoderBitRateKey: 160_000])
            for input in [picture, sound] {
                input.expectsMediaDataInRealTime = true
                new.add(input)
            }
            guard new.startWriting() else { throw new.error ?? CutError("The movie could not be written.") }
            new.startSession(atSourceTime: at)
            (writer, video, audio, begun) = (new, picture, sound, true)
            Self.log?("the first frame is in, \(size.width) x \(size.height)")
            early.forEach(hear)
            early = []
        }
        guard let writer, writer.status == .writing else { throw writer?.error ?? CutError("The movie could not be written.") }
        guard !held else { return }
        if joins {
            joins = false
            shift = at - latest - CMTime(value: 1, timescale: 30)
        }
        if video?.isReadyForMoreMediaData == true, let sample = moved(sample) {
            video?.append(sample)
            latest = at - shift
        }
    }

    private func hear(_ sample: CMSampleBuffer) {
        guard ended != nil else { return }
        // Sound gets here before its picture does. Without this the first word is clipped.
        guard begun else { return early.append(sample) }
        // Sound from before the pause ended has no picture to go with.
        guard !held, !joins else { return }
        if writer?.status == .writing, audio?.isReadyForMoreMediaData == true, let sample = moved(sample) { audio?.append(sample) }
    }

    // MARK: Pausing

    /// A pause leaves no hole: everything after it moves up.
    @MainActor func pause(_ now: Bool) {
        queue.async { [self] in
            if now { held = true } else if held { (held, joins) = (false, true) }
        }
    }
    private func moved(_ sample: CMSampleBuffer) -> CMSampleBuffer? {
        guard shift > .zero else { return sample }
        var timing = CMSampleTimingInfo(), out: CMSampleBuffer?
        guard CMSampleBufferGetSampleTimingInfo(sample, at: 0, timingInfoOut: &timing) == noErr else { return nil }
        timing.presentationTimeStamp = timing.presentationTimeStamp - shift
        timing.decodeTimeStamp = .invalid
        CMSampleBufferCreateCopyWithNewTiming(allocator: nil, sampleBuffer: sample, sampleTimingEntryCount: 1, sampleTimingArray: &timing, sampleBufferOut: &out)
        return out
    }
}
