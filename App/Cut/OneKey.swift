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
