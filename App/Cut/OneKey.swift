//  OneKey.swift
//  One key for the screen, one for the camera. The same key stops it.

import AVFoundation
import AppKit
import ScreenCaptureKit

@MainActor
enum OneKey {
    static func screen() {
        if CameraTake.shared.isRunning { return CameraTake.shared.stop() }
        let recorder = ScreenRecordingManager.shared
        if recorder.isActive { return recorder.stopRecording() }
        // A take without a voice cannot become a film, so the first press picks the Mac's microphone.
        // "No microphone" is a choice too, and it stays.
        if UserDefaults.standard.object(forKey: GibbonPreferences.recordingMicrophoneDeviceIDKey) == nil, let mic = microphone() { GibbonPreferences.recordingMicrophoneDeviceID = mic.uniqueID }
        guard ScreenPass.shared.look() else { return ScreenPass.shared.show() }
        Task { await start() }
    }
    /// From the card: a moment to breathe first.
    static func countedScreen() {
        guard ScreenPass.shared.look() else { return ScreenPass.shared.show() }
        Task {
            guard await CaptureCountdownPresenter.shared.runIfNeeded(seconds: GibbonPreferences.recordingStartDelaySeconds, displayID: nil, notch: true) else { return }
            await start()
        }
    }
    private static func start() async {
            do {
                let content = try await SCShareableContent.excludingDesktopWindows(false, onScreenWindowsOnly: true)
                let id = ActiveDisplayResolver.activeDisplayID(preferPointer: true) ?? CGMainDisplayID()
                guard let display = content.displays.first(where: { $0.displayID == id }) ?? content.displays.first else { return }
                ScreenRecordingManager.shared.startRecording(source: ScreenRecordingSource(kind: .fullscreen(display)))
            } catch {
                ScreenPass.shared.lost()
            }
    }

    static func camera() {
        if ScreenRecordingManager.shared.isActive { return ScreenRecordingManager.shared.stopRecording() }
        CameraTake.shared.isRunning ? CameraTake.shared.stop() : CameraTake.shared.start()
    }

    /// The microphone they picked, or the Mac's when that one is not here. Their pick stays: headphones come back.
    nonisolated static func usualMicrophone() -> AVCaptureDevice? { AVCaptureDevice.default(for: .audio) }
    nonisolated static func microphone(_ id: String) -> AVCaptureDevice? { RecordingDeviceCatalog.microphone(withID: id) ?? usualMicrophone() }
    static func microphone() -> AVCaptureDevice? {
        microphone(GibbonPreferences.recordingMicrophoneDeviceID)
    }
}
