//  Take.swift
//  One recording, seen the way the film needs it: a picture, a voice, and sometimes a face.

import AVFoundation
import AppKit

nonisolated struct Take: Sendable {
    let session: RecordingSession
    var isCamera: Bool { FileManager.default.fileExists(atPath: session.directoryURL.appendingPathComponent("camera-take").path) }
    var movie: URL { session.screenURL }
    var camera: URL? { session.hasCamera ? session.cameraURL : nil }
    var cameraLead: Double { session.loadCaptureManifest()?.cameraLeadIn ?? 0 }
    var workFolder: URL { session.directoryURL.appendingPathComponent("cut", isDirectory: true) }

    func size(of url: URL) async throws -> CGSize {
        guard let track = try await AVURLAsset(url: url).loadTracks(withMediaType: .video).first else {
            throw CutError("This recording has no picture.")
        }
        let (size, transform) = try await track.load(.naturalSize, .preferredTransform)
        let turned = size.applying(transform)
        return CGSize(width: abs(turned.width), height: abs(turned.height))
    }

    func duration() async throws -> Double { try await AVURLAsset(url: movie).load(.duration).seconds }

    /// Words are kept beside the take, so trying another look never listens twice.
    func words() async throws -> [RecordingTranscriptWord] {
        try FileManager.default.createDirectory(at: workFolder, withIntermediateDirectories: true)
        let saved = workFolder.appendingPathComponent("words.json")
        if let data = try? Data(contentsOf: saved), let words = try? JSONDecoder().decode([RecordingTranscriptWord].self, from: data) { return words }
        var words: [RecordingTranscriptWord] = []
        do {
            words = try await RecordingTranscriptionService.transcribe(screenMovieURL: movie).words.filter { !$0.displayText.isEmpty }
        } catch RecordingTranscriptionService.TranscriptionError.noSpeechDetected {}  // Nobody talking is an answer, not a mistake.
        try JSONEncoder().encode(words).write(to: saved)
        return words
    }

    /// Twelve stills on one sheet with their times, so the model can see what was on screen and when.
    func contactSheet(duration: Double) async throws -> URL {
        let url = workFolder.appendingPathComponent("take.jpg")
        let stills = 12
        let columns = 4
        let cell = CGSize(width: 480, height: 300)
        let generator = AVAssetImageGenerator(asset: AVURLAsset(url: movie))
        generator.maximumSize = CGSize(width: 960, height: 600)
        generator.appliesPreferredTrackTransform = true
        var pictures: [(Double, CGImage)] = []
        for index in 0..<stills {
            let time = duration * (Double(index) + 0.5) / Double(stills)
            if let image = try? await generator.image(at: CMTime(seconds: time, preferredTimescale: 600)).image { pictures.append((time, image)) }
        }
        try await MainActor.run { try Sheet.write(pictures.map { (String(format: "%.1f s", $0.0), $0.1) }, columns: columns, cell: cell, to: url) }
        return url
    }

    /// Clicks and shortcuts, thinned to what helps choose a close-up.
    func actions() -> String {
        guard let capture = session.loadPointerCapture() else { return "none recorded" }
        let clicks = capture.presses.prefix(60).map { String(format: "%.1fs click at %.2f,%.2f", $0.time, $0.x, $0.y) }
        return clicks.isEmpty ? "none recorded" : clicks.joined(separator: "; ")
    }
}
