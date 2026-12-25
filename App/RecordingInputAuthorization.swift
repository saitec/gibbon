//
//  RecordingInputAuthorization.swift
//  Gibbon
//
//  Resolves camera and microphone authorization before a recording input is
//  persisted. Denied access opens the setup window on the right step
//  instead of failing later while the recording stream is starting.
//

import AppKit
import AVFoundation

@MainActor
enum RecordingInputAuthorization {
    enum Input {
        case camera
        case microphone

        fileprivate var mediaType: AVMediaType {
            switch self {
            case .camera:
                .video
            case .microphone:
                .audio
            }
        }
    }

    static func status(for input: Input) -> AVAuthorizationStatus {
        AVCaptureDevice.authorizationStatus(for: input.mediaType)
    }

    /// Requests access when it has not been decided yet. Denied or restricted
    /// access is explained immediately so callers never persist an unusable
    /// recording-device selection.
    static func ensureAccess(for input: Input) async -> Bool {
        let granted = await requestAccess(for: input)
        guard !granted else { return true }

        OnboardingWindowController.fix(input == .camera ? .camera : .microphone)
        return false
    }

    /// Resolves access without presenting UI. Recording startup uses this to
    /// collect all unavailable optional inputs into one downgrade warning.
    static func requestAccess(for input: Input) async -> Bool {
        switch status(for: input) {
        case .authorized:
            return true
        case .notDetermined:
            return await AVCaptureDevice.requestAccess(for: input.mediaType)
        case .denied, .restricted:
            return false
        @unknown default:
            return false
        }
    }
}
