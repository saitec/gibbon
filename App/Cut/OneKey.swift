//  OneKey.swift
//  One key for the screen, one for the camera. The same key stops it.

import AVFoundation
import ScreenCaptureKit
import SwiftUI

@MainActor
enum OneKey {
    static func screen() {
        if CameraTake.shared.isRunning { return CameraTake.shared.stop() }
        let recorder = ScreenRecordingManager.shared
        if recorder.isActive { return recorder.stopRecording() }
        useAMicrophone()
        Task {
            do {
                let content = try await SCShareableContent.excludingDesktopWindows(false, onScreenWindowsOnly: true)
                let id = ActiveDisplayResolver.activeDisplayID(preferPointer: true) ?? CGMainDisplayID()
                guard let display = content.displays.first(where: { $0.displayID == id }) ?? content.displays.first else { return }
                recorder.startRecording(source: ScreenRecordingSource(kind: .fullscreen(display)))
            } catch {
                // Not allowed yet: the recorder's own check explains and opens the right settings page.
                RecordingPickerPresenter.shared.show()
            }
        }
    }

    static func camera() {
        if ScreenRecordingManager.shared.isActive { return ScreenRecordingManager.shared.stopRecording() }
        CameraTake.shared.isRunning ? CameraTake.shared.stop() : CameraTake.shared.start()
    }

    /// A take without a voice cannot become a film, so the first press picks the Mac's microphone.
    static func useAMicrophone() {
        if RecordingDeviceCatalog.microphone(withID: GibbonPreferences.recordingMicrophoneDeviceID) == nil,
            let mic = AVCaptureDevice.default(for: .audio)
        {
            GibbonPreferences.recordingMicrophoneDeviceID = mic.uniqueID
        }
    }
}

/// The camera and microphone straight to one movie, with a small round mirror so you can see yourself.
@MainActor @Observable
final class CameraTake: NSObject, AVCaptureFileOutputRecordingDelegate {
    static let shared = CameraTake()
    private(set) var isRunning = false
    private(set) var began = Date()
    @ObservationIgnored private var capture: AVCaptureSession?
    @ObservationIgnored private var output: AVCaptureMovieFileOutput?
    @ObservationIgnored private var session: RecordingSession?
    @ObservationIgnored private var panel: NSPanel?

    func start() {
        guard !isRunning else { return }
        isRunning = true
        Task {
            guard await AVCaptureDevice.requestAccess(for: .video), await AVCaptureDevice.requestAccess(for: .audio) else {
                return fail("Gibbon needs the camera and the microphone. Allow both in System Settings, Privacy & Security.")
            }
            OneKey.useAMicrophone()
            do {
                guard
                    let camera = RecordingDeviceCatalog.camera(withID: GibbonPreferences.recordingCameraDeviceID)
                        ?? AVCaptureDevice.default(for: .video),
                    let mic = RecordingDeviceCatalog.microphone(withID: GibbonPreferences.recordingMicrophoneDeviceID)
                else { return fail("No camera or microphone was found.") }
                let capture = AVCaptureSession()
                let output = AVCaptureMovieFileOutput()
                let session = try RecordingSessionStore.createSession()
                self.session = session
                capture.beginConfiguration()
                capture.sessionPreset = .high
                for device in [camera, mic] {
                    let input = try AVCaptureDeviceInput(device: device)
                    guard capture.canAddInput(input) else { throw CutError("\(device.localizedName) is busy in another app.") }
                    capture.addInput(input)
                }
                guard capture.canAddOutput(output) else { throw CutError("The camera could not start.") }
                capture.addOutput(output)
                capture.commitConfiguration()
                self.capture = capture
                self.output = output
                await Self.run(capture)
                guard isRunning else { return tidy(keep: false) }
                show(capture)
                began = Date()
                output.startRecording(to: session.screenURL, recordingDelegate: self)
            } catch { fail(error.localizedDescription) }
        }
    }

    func stop() { if output?.isRecording == true { output?.stopRecording() } else { tidy(keep: false) } }

    @concurrent nonisolated private static func run(_ capture: AVCaptureSession) async { capture.startRunning() }

    nonisolated func fileOutput(
        _ output: AVCaptureFileOutput, didFinishRecordingTo url: URL, from connections: [AVCaptureConnection], error: (any Error)?
    ) {
        let saved = error == nil || ((error as NSError?)?.userInfo[AVErrorRecordingSuccessfullyFinishedKey] as? Bool == true)
        let reason = error?.localizedDescription
        Task { @MainActor in
            guard saved, let session = self.session else { return self.fail(reason ?? "The camera stopped early.") }
            self.tidy(keep: true)
            let take = Take(session: session)
            FileManager.default.createFile(atPath: session.directoryURL.appendingPathComponent("camera-take").path, contents: Data())
            if let size = try? await take.size(of: session.screenURL), let duration = try? await take.duration() {
                var manifest = CaptureManifest()
                manifest.duration = duration
                manifest.pixelWidth = Int(size.width)
                manifest.pixelHeight = Int(size.height)
                manifest.includesMicrophone = true
                try? session.writeCaptureManifest(manifest)
            }
            _ = await ScreenshotHistoryStore.shared.importRecordingSession(session)
            RecordingProjectStore.shared.reload()
            TinyWindow.shared.show(session)
        }
    }

    private func fail(_ text: String) {
        tidy(keep: false)
        let alert = NSAlert()
        alert.messageText = "The camera take did not start"
        alert.informativeText = text
        NSApp.activate(ignoringOtherApps: true)
        alert.runModal()
    }

    private func tidy(keep: Bool) {
        let running = capture
        Task.detached { running?.stopRunning() }
        if !keep, let session { RecordingSessionStore.deleteSession(session) }
        panel?.orderOut(nil)
        panel = nil
        capture = nil
        output = nil
        session = keep ? session : nil
        isRunning = false
    }

    private func show(_ capture: AVCaptureSession) {
        let panel = NSPanel(
            contentRect: CGRect(x: 0, y: 0, width: 220, height: 268), styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.level = .floating
        panel.isMovableByWindowBackground = true
        panel.isReleasedWhenClosed = false
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        panel.contentView = NSHostingView(rootView: CameraMirror(capture: capture))
        if let area = NSScreen.main?.visibleFrame { panel.setFrameOrigin(NSPoint(x: area.midX - 110, y: area.minY + 28)) }
        panel.orderFrontRegardless()
        self.panel = panel
    }
}

private struct CameraMirror: View {
    let capture: AVCaptureSession
    var body: some View {
        VStack(spacing: 10) {
            CameraPicture(capture: capture).frame(width: 200, height: 200).clipShape(.circle).overlay {
                Circle().strokeBorder(.white.opacity(0.35), lineWidth: 1)
            }
            HStack(spacing: 10) {
                TimelineView(.periodic(from: .now, by: 1)) { now in
                    let s = max(0, Int(now.date.timeIntervalSince(CameraTake.shared.began)))
                    Text(String(format: "%d:%02d", s / 60, s % 60)).monospacedDigit().font(.sloosh(14, .medium)).foregroundStyle(.white)
                }
                Button("Stop", systemImage: "stop.fill") { CameraTake.shared.stop() }.buttonStyle(Keycap(tone: .yellow))
            }
            .padding(.leading, 14).padding(5).background(.black, in: .rect(cornerRadius: 12))
        }
    }
}

private struct CameraPicture: NSViewRepresentable {
    let capture: AVCaptureSession
    func makeNSView(context: Context) -> NSView {
        let view = NSView()
        view.wantsLayer = true
        let layer = AVCaptureVideoPreviewLayer(session: capture)
        layer.videoGravity = .resizeAspectFill
        layer.frame = CGRect(x: 0, y: 0, width: 200, height: 200)
        if let link = layer.connection, link.isVideoMirroringSupported {
            link.automaticallyAdjustsVideoMirroring = false
            link.isVideoMirrored = true
        }
        view.layer = layer
        return view
    }
    func updateNSView(_ view: NSView, context: Context) {}
}
