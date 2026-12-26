//  FilmMaker.swift
//  Pictures to H.264, voice and score to one mix, then both into a file.

import AVFoundation
import AppKit

@MainActor
enum FilmMaker {
    static func render(stages: [FilmStage], layout: FilmLayout, take: Take, fps: Int32 = 30, to url: URL, progress: (Double) -> Void) async throws {
        // Names of their own, so throwing them away later never touches the next film's.
        let scraps = FileManager.default.temporaryDirectory, name = UUID().uuidString
        let picture = scraps.appendingPathComponent(name + "-picture.mp4"), sound = scraps.appendingPathComponent(name + "-sound.m4a")
        let reel = Reel(layout.width, layout.height, fps: fps)
        defer {
            reel.drop()
            toss(picture, sound)
        }
        let frames = Int(layout.duration * Double(fps))
        if try await !Chip.draw(layout, take: take, fps: fps, frames: frames, to: picture, progress: progress) {
        try await reel.open(picture)
        // Most of the time goes to waiting for WebKit, so several stages each draw every n-th frame, a little ahead.
        var waiting: [Task<CGImage, any Error>] = []
        defer { waiting.forEach { $0.cancel() } }
        var last = Array(repeating: Task<Void, Never> {}, count: stages.count)
        func order(_ frame: Int) {
            let lane = frame % stages.count
            let before = last[lane]
            let stage = stages[lane]
            let job = Task {
                await before.value
                try Task.checkCancellation()
                return try await stage.picture(at: Double(frame) / Double(fps))
            }
            waiting.append(job)
            last[lane] = Task { _ = await job.result }
        }
        for frame in 0..<min(frames, stages.count * 2) { order(frame) }
        for frame in 0..<frames {
            try Task.checkCancellation()
            let image = try await waiting.removeFirst().value
            if frame + stages.count * 2 < frames { order(frame + stages.count * 2) }
            try await reel.add(image, at: frame)
            progress(Double(frame + 1) / Double(frames))
        }
        try await reel.finish()
        }
        try await mix(layout: layout, take: take, to: sound)

        let both = AVMutableComposition()
        let length = CMTime(seconds: Double(frames) / Double(fps), preferredTimescale: 600)
        let parts = [(AVURLAsset(url: picture), AVMediaType.video), (AVURLAsset(url: sound), .audio)]
        for (file, type) in parts {
            guard let track = try await file.loadTracks(withMediaType: type).first,
                let slot = both.addMutableTrack(withMediaType: type, preferredTrackID: kCMPersistentTrackID_Invalid)
            else { throw CutError("The film's parts could not be joined.") }
            let range = try await track.load(.timeRange)
            try slot.insertTimeRange(CMTimeRange(start: .zero, duration: min(length, range.duration)), of: track, at: .zero)
        }
        guard let export = AVAssetExportSession(asset: both, presetName: AVAssetExportPresetPassthrough) else {
            throw CutError("The film could not be saved.")
        }
        export.shouldOptimizeForNetworkUse = true
        // An older film of the same name stays until this one is whole. Stop or a crash never leaves the person with nothing.
        let fresh = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + ".mp4")
        defer { toss(fresh) }
        try await export.export(to: fresh, as: .mp4)
        withExtendedLifetime(parts) {}
        try Task.checkCancellation()
        try await Task.detached {
            try? FileManager.default.removeItem(at: url)
            try FileManager.default.moveItem(at: fresh, to: url)
        }.value
    }
    /// Deleting a big file can take a second on a busy disk, and the window should not wait for it.
    private static func toss(_ files: URL...) { Task.detached { for file in files { try? FileManager.default.removeItem(at: file) } } }

    /// Real sounds for things that happen on screen. Each file plays at most once in a film, and no sweep of any kind is in the box.
    private static let effects: [String: [String]] = [
        "land": ["impact-deep-soft", "impact-heavy-soft"], "count": ["money-coin-stack", "money-register"],
        "pile": ["money-notes", "props-page-turn"],
        "card": ["foley-card-touch", "foley-paper-touch", "foley-wood-touch", "foley-plastic-touch", "foley-glass-touch"],
        "snap": ["mechanical-latch-heavy", "click-snap-firm"],
        "step": ["click-latch-soft", "click-clip-soft", "click-clip-firm", "mechanical-lock-light"],
        "click": ["click-button-medium", "mechanical-shutter-light"],
        "button": ["mechanical-lock-heavy", "click-clap-medium"], "end": ["props-book-close", "impact-light-soft"],
    ]

    /// Paper looks sound like paper, playful looks like toys. Whatever a set doesn't have comes from the usual one.
    private static let sets: [String: [String: [String]]] = [
        "paper": [
            "card": ["play-paper-flick", "foley-paper-touch", "play-paper-slide", "foley-card-touch"], "land": ["play-tape-rip", "props-book-close"], "step": ["play-marker", "props-page-turn"],
            "pile": ["money-notes"], "snap": ["click-clip-firm"], "end": ["props-book-close"],
        ],
        "play": [
            "card": ["play-pop-up", "foley-plastic-touch", "foley-card-touch"], "land": ["impact-light-soft", "play-success"], "step": ["click-clip-soft", "play-ding"], "count": ["play-bling", "money-coin-stack"],
            "snap": ["click-snap-firm"], "end": ["play-sparkle"],
        ],
    ]

    static func mix(layout: FilmLayout, take: Take, to url: URL) async throws {
        let whole = AVMutableComposition()
        let length = CMTime(seconds: layout.duration, preferredTimescale: 48_000)
        var levels: [AVMutableAudioMixInputParameters] = []
        // A track does not keep its file open, so the files are held here until the mix is written.
        var files: [AVURLAsset] = []
        func open(_ url: URL) -> AVURLAsset {
            let file = AVURLAsset(url: url, options: [AVURLAssetPreferPreciseDurationAndTimingKey: true])
            files.append(file)
            return file
        }
        defer { files.removeAll() }
        func t(_ seconds: Double) -> CMTime { CMTime(seconds: seconds, preferredTimescale: 48_000) }
        func slot() -> (AVMutableCompositionTrack, AVMutableAudioMixInputParameters) {
            let track = whole.addMutableTrack(withMediaType: .audio, preferredTrackID: kCMPersistentTrackID_Invalid)!
            let level = AVMutableAudioMixInputParameters(track: track)
            levels.append(level)
            return (track, level)
        }
        // Voice: two tracks take turns, so every join can fade out and in instead of clicking.
        if !layout.voice.isEmpty, let source = try await narration(of: open(take.movie)) {
            let gain = try await voiceGain(files[0], source)
            let pair = [slot(), slot()]
            let limit = try await source.load(.timeRange).end.seconds
            for (index, piece) in layout.voice.enumerated() {
                let (track, level) = pair[index % 2]
                let end = min(piece.to, limit)
                let size = end - piece.from
                guard size > 0.08 else { continue }
                try track.insertTimeRange(CMTimeRange(start: t(piece.from), duration: t(size)), of: source, at: t(piece.at))
                level.setVolumeRamp(fromStartVolume: 0, toEndVolume: gain, timeRange: CMTimeRange(start: t(piece.at), duration: t(0.02)))
                level.setVolumeRamp(
                    fromStartVolume: gain, toEndVolume: 0, timeRange: CMTimeRange(start: t(piece.at + size - 0.03), duration: t(0.03)))
            }
        }
        // Score: under the voice, up in the gaps, gone by the last frame.
        if let file = Bundle.main.resourceURL?.appendingPathComponent("Sound/bed-\(layout.bed).m4a"),
            let bed = try? await open(file).loadTracks(withMediaType: .audio).first
        {
            let (track, level) = slot()
            let size = try await bed.load(.timeRange).duration.seconds
            var at = 0.0
            while at < layout.duration {
                let part = min(size, layout.duration - at)
                try track.insertTimeRange(CMTimeRange(start: .zero, duration: t(part)), of: bed, at: t(at))
                at += part
            }
            let open: Float = 0.34
            let under: Float = 0.15
            var talk: [(Double, Double)] = []
            for piece in layout.voice.sorted(by: { $0.at < $1.at }) {
                let a = piece.at
                let b = piece.at + piece.to - piece.from
                if let last = talk.last, a - last.1 < 0.9 { talk[talk.count - 1].1 = b } else { talk.append((a, b)) }
            }
            level.setVolumeRamp(fromStartVolume: 0, toEndVolume: open, timeRange: CMTimeRange(start: .zero, duration: t(0.12)))
            var cursor = 0.12
            for (a, b) in talk {
                let down = max(cursor, a - 0.3)
                let low = max(down + 0.05, a)
                let up = min(b, layout.duration - 1.6)
                level.setVolumeRamp(fromStartVolume: open, toEndVolume: under, timeRange: CMTimeRange(start: t(down), duration: t(low - down)))
                guard up > low else {
                    cursor = low
                    continue
                }
                level.setVolumeRamp(fromStartVolume: under, toEndVolume: open, timeRange: CMTimeRange(start: t(up), duration: t(0.45)))
                cursor = up + 0.45
            }
            level.setVolumeRamp(
                fromStartVolume: open, toEndVolume: 0,
                timeRange: CMTimeRange(start: t(max(cursor, layout.duration - 1.1)), duration: t(min(1.1, layout.duration - cursor))))
        }
        var used = Set<String>()
        var last = -1.0
        for event in layout.events where event.time - last > 0.16 && event.time < layout.duration - 0.3 {
            guard let name = ((sets[layout.sounds]?[event.kind] ?? []) + (effects[event.kind] ?? [])).first(where: { !used.contains($0) }),
                let file = Bundle.main.resourceURL?.appendingPathComponent("Sound/\(name).m4a"),
                let sound = try? await open(file).loadTracks(withMediaType: .audio).first
            else { continue }
            used.insert(name)
            last = event.time
            let (track, level) = slot()
            let size = min(try await sound.load(.timeRange).duration.seconds, layout.duration - event.time)
            try track.insertTimeRange(CMTimeRange(start: .zero, duration: t(size)), of: sound, at: t(event.time))
            level.setVolume(0.34, at: .zero)
        }
        guard whole.tracks.contains(where: { !$0.segments.isEmpty }),
            let reader = try? AVAssetReader(asset: whole)
        else { throw CutError("The sound could not be mixed.") }
        let mix = AVMutableAudioMix()
        mix.inputParameters = levels
        // Always mixed at 48 kHz in stereo. A headset records at 16 kHz, and a film that kept that could not be saved at all.
        let output = AVAssetReaderAudioMixOutput(
            audioTracks: whole.tracks.filter { !$0.segments.isEmpty },
            audioSettings: [
                AVFormatIDKey: kAudioFormatLinearPCM, AVSampleRateKey: 48_000, AVNumberOfChannelsKey: 2, AVLinearPCMBitDepthKey: 32,
                AVLinearPCMIsFloatKey: true, AVLinearPCMIsBigEndianKey: false, AVLinearPCMIsNonInterleaved: false,
            ])
        output.audioMix = mix
        reader.add(output)
        reader.timeRange = CMTimeRange(start: .zero, duration: length)
        try? FileManager.default.removeItem(at: url)
        nonisolated(unsafe) let (from, pieces) = (reader, output)
        let frames = Int(layout.duration * 48_000)
        try await Task.detached { try master(from, pieces, frames: frames, to: url) }.value
        withExtendedLifetime(files) {}
    }

    /// Brings the whole film to the level people expect online, and catches single loud syllables before they clip.
    nonisolated private static func master(_ reader: AVAssetReader, _ output: AVAssetReaderOutput, frames: Int, to: URL) throws {
        let rate = 48_000.0
        guard let format = AVAudioFormat(standardFormatWithSampleRate: rate, channels: 2),
            let sound = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(max(1, frames))), let into = sound.floatChannelData,
            reader.startReading()
        else { throw reader.error ?? CutError("The sound could not be finished.") }
        var at = 0
        while let sample = output.copyNextSampleBuffer() {
            guard let block = CMSampleBufferGetDataBuffer(sample) else { continue }
            var raw = [Float](repeating: 0, count: CMBlockBufferGetDataLength(block) / 4)
            CMBlockBufferCopyDataBytes(block, atOffset: 0, dataLength: raw.count * 4, destination: &raw)
            let size = min(raw.count / 2, frames - at)
            for i in 0..<max(0, size) { (into[0][at + i], into[1][at + i]) = (raw[i * 2], raw[i * 2 + 1]) }
            at += max(0, size)
        }
        if let error = reader.error { throw error }
        // A mix that ends early is quiet to the end, so the film and its sound are the same length.
        for i in at..<max(at, frames) { (into[0][i], into[1][i]) = (0, 0) }
        sound.frameLength = AVAudioFrameCount(frames)
        guard let data = sound.floatChannelData else { throw CutError("The sound could not be finished.") }
        let count = Int(sound.frameLength)
        let channels = Int(sound.format.channelCount)
        let block = Int(rate * 0.4)
        var loud: [Double] = []
        for start in stride(from: 0, to: max(1, count - block), by: block / 2) {
            var sum = 0.0
            for c in 0..<channels {
                for i in start..<min(count, start + block) {
                    let v = Double(data[c][i])
                    sum += v * v
                }
            }
            loud.append(sum / Double(block * channels))
        }
        let top = loud.max() ?? 0
        let talk = loud.filter { $0 > top / 100 }
        let level = (talk.reduce(0, +) / Double(max(1, talk.count))).squareRoot()
        let gain = Float(min(4, 0.135 / max(0.004, level)))
        let ceiling: Float = 0.8
        let ahead = Int(rate * 0.004)
        let release = Float(exp(-1 / (rate * 0.09)))
        // The needed cut for each sample, spread a few milliseconds early so it never sounds like a click.
        var need = [Float](repeating: 1, count: count)
        for i in 0..<count {
            var peak: Float = 0
            for c in 0..<channels { peak = max(peak, abs(data[c][i]) * gain) }
            if peak > ceiling { need[i] = ceiling / peak }
        }
        var hold = [Float](repeating: 1, count: count)
        var least: Float = 1
        var left = 0
        for i in stride(from: count - 1, through: 0, by: -1) {
            if need[i] <= least {
                least = need[i]
                left = ahead * 2
            } else if left > 0 {
                left -= 1
            } else {
                least = need[i]
            }
            hold[i] = least
        }
        var now: Float = 1
        let attack = Float(exp(-1 / Double(max(1, ahead / 3))))
        for i in 0..<count {
            now = hold[i] < now ? hold[i] + (now - hold[i]) * attack : hold[i] + (now - hold[i]) * release
            for c in 0..<channels { data[c][i] = max(-0.89, min(0.89, data[c][i] * gain * now)) }
        }
        let out = try AVAudioFile(
            forWriting: to,
            settings: [AVFormatIDKey: kAudioFormatMPEG4AAC, AVSampleRateKey: rate, AVNumberOfChannelsKey: channels, AVEncoderBitRateKey: 192_000],
            commonFormat: .pcmFormatFloat32, interleaved: false)
        try out.write(from: sound)
    }

    /// The recorder writes system audio in stereo and the microphone in mono; the mono track is the voice.
    private static func narration(of asset: AVURLAsset) async throws -> AVAssetTrack? {
        let tracks = try await asset.loadTracks(withMediaType: .audio)
        for track in tracks where tracks.count > 1 {
            if try await track.load(.formatDescriptions).compactMap({ $0.audioStreamBasicDescription?.mChannelsPerFrame }).max() == 1 { return track }
        }
        return tracks.last
    }

    /// Brings any microphone to the same speaking level: the loud part of speech lands near -12 dB, and quiet rooms are not pumped past 12 dB.
    @concurrent nonisolated private static func voiceGain(_ asset: AVAsset, _ track: AVAssetTrack) async throws -> Float {
        let reader = try AVAssetReader(asset: asset)
        let output = AVAssetReaderTrackOutput(
            track: track,
            outputSettings: [
                AVFormatIDKey: kAudioFormatLinearPCM, AVLinearPCMBitDepthKey: 16, AVLinearPCMIsFloatKey: false, AVLinearPCMIsBigEndianKey: false,
                AVLinearPCMIsNonInterleaved: false, AVNumberOfChannelsKey: 1, AVSampleRateKey: 16_000,
            ])
        reader.add(output)
        reader.timeRange = CMTimeRange(start: .zero, duration: CMTime(seconds: 240, preferredTimescale: 600))
        reader.startReading()
        var loud: [Float] = []
        while let sample = output.copyNextSampleBuffer(), let block = CMSampleBufferGetDataBuffer(sample) {
            var data = Data(count: CMBlockBufferGetDataLength(block))
            _ = data.withUnsafeMutableBytes { CMBlockBufferCopyDataBytes(block, atOffset: 0, dataLength: $0.count, destination: $0.baseAddress!) }
            data.withUnsafeBytes { raw in
                let samples = raw.bindMemory(to: Int16.self)
                for start in stride(from: 0, to: samples.count - 799, by: 800) {
                    var sum: Float = 0
                    for i in start..<start + 800 {
                        let v = Float(samples[i]) / 32768
                        sum += v * v
                    }
                    loud.append((sum / 800).squareRoot())
                }
            }
        }
        guard loud.count > 10 else { return 1 }
        loud.sort()
        return min(4, max(0.2, 0.24 / max(0.001, loud[Int(Double(loud.count) * 0.92)])))
    }
}

/// Writes pictures to H.264 on a thread of its own, so the window never waits for the encoder.
nonisolated private final class Reel: @unchecked Sendable {
    private let queue = DispatchQueue(label: "ai.sloosh.gibbon.reel", qos: .userInitiated)
    private let width: Int, height: Int, fps: Int32
    private var writer: AVAssetWriter?, input: AVAssetWriterInput?, adaptor: AVAssetWriterInputPixelBufferAdaptor?
    init(_ width: Int, _ height: Int, fps: Int32) { (self.width, self.height, self.fps) = (width, height, fps) }

    private func work<T: Sendable>(_ job: @escaping @Sendable () throws -> T) async throws -> T {
        try await withCheckedThrowingContinuation { answer in queue.async { answer.resume(with: Result { try job() }) } }
    }
    func open(_ url: URL) async throws {
        try await work { [self] in
            let writer = try AVAssetWriter(outputURL: url, fileType: .mp4)
            let input = AVAssetWriterInput(
                mediaType: .video,
                outputSettings: [
                    AVVideoCodecKey: AVVideoCodecType.h264, AVVideoWidthKey: width, AVVideoHeightKey: height,
                    AVVideoColorPropertiesKey: [
                        AVVideoColorPrimariesKey: AVVideoColorPrimaries_ITU_R_709_2, AVVideoTransferFunctionKey: AVVideoTransferFunction_ITU_R_709_2,
                        AVVideoYCbCrMatrixKey: AVVideoYCbCrMatrix_ITU_R_709_2,
                    ],
                    AVVideoCompressionPropertiesKey: [
                        AVVideoAverageBitRateKey: width * height * 3, AVVideoProfileLevelKey: AVVideoProfileLevelH264HighAutoLevel,
                        AVVideoMaxKeyFrameIntervalKey: fps * 2,
                    ],
                ])
            input.expectsMediaDataInRealTime = false
            adaptor = AVAssetWriterInputPixelBufferAdaptor(
                assetWriterInput: input,
                sourcePixelBufferAttributes: [
                    kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA, kCVPixelBufferWidthKey as String: width,
                    kCVPixelBufferHeightKey as String: height,
                ])
            writer.add(input)
            guard writer.startWriting() else { throw writer.error ?? CutError("The film file could not be created.") }
            writer.startSession(atSourceTime: .zero)
            (self.writer, self.input) = (writer, input)
        }
    }
    func add(_ image: CGImage, at frame: Int) async throws {
        try await work { [self] in
            guard let input, let adaptor else { throw CancellationError() }
            var buffer: CVPixelBuffer?
            guard let pool = adaptor.pixelBufferPool, CVPixelBufferPoolCreatePixelBuffer(nil, pool, &buffer) == kCVReturnSuccess, let buffer else {
                throw CutError("The Mac ran out of memory while drawing.")
            }
            CVPixelBufferLockBaseAddress(buffer, [])
            let context = CGContext(
                data: CVPixelBufferGetBaseAddress(buffer), width: width, height: height, bitsPerComponent: 8,
                bytesPerRow: CVPixelBufferGetBytesPerRow(buffer), space: CGColorSpace(name: CGColorSpace.sRGB)!,
                bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue)
            context?.interpolationQuality = .high
            context?.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
            CVPixelBufferUnlockBaseAddress(buffer, [])
            while !input.isReadyForMoreMediaData, writer?.status == .writing { Thread.sleep(forTimeInterval: 0.002) }
            guard adaptor.append(buffer, withPresentationTime: CMTime(value: CMTimeValue(frame), timescale: fps)) else {
                throw writer?.error ?? CutError("A frame could not be saved.")
            }
        }
    }
    func finish() async throws {
        let done = try await work { [self] in
            input?.markAsFinished()
            return writer
        }
        await done?.finishWriting()
        if let error = done?.error { throw error }
    }
    func drop() {
        queue.async { [self] in
            if writer?.status == .writing { writer?.cancelWriting() }
            (writer, input, adaptor) = (nil, nil, nil)
        }
    }
}
