//  FrameReader.swift
//  Frames of a recording, read straight through. Looking each one up by itself took fifty milliseconds a frame,
//  because the Mac starts again from the last whole picture every time. A film asks in order, so this reads in order.

import AVFoundation
import CoreImage

nonisolated final class FrameReader: @unchecked Sendable {
    /// `until` is when the next one takes over. The newest frame of a run does not know yet, so nobody gets it by mistake after a jump.
    private struct Frame { let at: Double, picture: CVPixelBuffer; var until: Double }
    private let asset: AVURLAsset, track: AVAssetTrack, size: CGSize
    private let queue = DispatchQueue(label: "ai.sloosh.gibbon.frames", qos: .userInitiated)
    // Only touched on `queue`.
    private var reader: AVAssetReader?, output: AVAssetReaderTrackOutput?
    private var kept: [Frame] = [], newest = -1.0, first = -1.0, limit = Double.infinity, ended = false
    private var jpegs: [Double: Data] = [:]
    // The Mac has only so many video decoders. When they run out it does not say no, it just never answers.
    private let lock = NSLock()
    private let decoder = DispatchQueue(label: "ai.sloosh.gibbon.decoder", qos: .userInitiated)
    private var gaveUp = false
    /// How many times a read had to be given up. For the checks.
    nonisolated(unsafe) static var stuck = 0

    private static let paint = CIContext(options: [.cacheIntermediates: false])
    private static let shelf = NSMapTable<NSString, FrameReader>.strongToWeakObjects()

    /// One reader for each file, shared by every page drawing it. Nil when the picture is turned, which the slower way handles.
    @MainActor static func of(_ url: URL, wide: CGFloat = 1920) async -> FrameReader? {
        if let here = shelf.object(forKey: url.path as NSString) { return here }
        let asset = AVURLAsset(url: url)
        guard let track = try? await asset.loadTracks(withMediaType: .video).first,
            let (natural, turn) = try? await track.load(.naturalSize, .preferredTransform), turn.isIdentity, natural.width > 0
        else { return nil }
        let k = min(1, wide / max(natural.width, natural.height))
        let new = FrameReader(asset: asset, track: track, size: CGSize(width: (natural.width * k / 2).rounded() * 2, height: (natural.height * k / 2).rounded() * 2))
        shelf.setObject(new, forKey: url.path as NSString)
        return new
    }
    private init(asset: AVURLAsset, track: AVAssetTrack, size: CGSize) {
        self.asset = asset
        self.track = track
        self.size = size
    }
    deinit { reader?.cancelReading() }

    /// The next picture, waited for on a thread of its own. No answer in four seconds and we walk away: "stop" doesn't always wake it.
    /// From then on this file is read the slower way.
    private func waiting(_ out: AVAssetReaderTrackOutput) -> CMSampleBuffer? {
        final class Answer: @unchecked Sendable { var sample: CMSampleBuffer?; let came = DispatchSemaphore(value: 0) }
        nonisolated(unsafe) let out = out
        let answer = Answer()
        decoder.async { answer.sample = out.copyNextSampleBuffer(); answer.came.signal() }
        if answer.came.wait(timeout: .now() + 4) == .success { return answer.sample }
        lock.withLock { gaveUp = true; Self.stuck += 1 }
        reader?.cancelReading()
        return nil
    }

    /// The frame showing at `time`, as a JPEG. Nil when it could not be read.
    func jpeg(at time: Double) async -> Data? {
        await withCheckedContinuation { done in queue.async { done.resume(returning: self.find(max(0, time))) } }
    }

    private func find(_ time: Double) -> Data? {
        if lock.withLock({ gaveUp }) { return nil }
        let time = time + 0.001
        func shown() -> Frame? { kept.last { $0.at <= time && time < $0.until } }
        limit = time + 1
        var frame = shown()
        // A film asks in order. Anything else is a cut: start again there. A still screen may not have sent a frame for a while, so then from further back.
        var tries = [0.5, 4, .infinity][...]
        if frame == nil, reader != nil, !ended, time >= newest, time < newest + 1.5 { frame = readOn(shown) }
        while frame == nil, !lock.withLock({ gaveUp }), let back = tries.popFirst() {
            begin(max(0, time - back))
            frame = readOn(shown)
            // Before the very first frame there is only the first frame.
            if frame == nil, back == .infinity || time <= back { frame = kept.last { $0.at == first } }
        }
        guard let frame else { return nil }
        if let ready = jpegs[frame.at] { return ready }
        // Footage that does not name its colours is shown as it is. Core Image would guess, and make it a little lighter.
        let named = CVBufferCopyAttachment(frame.picture, kCVImageBufferTransferFunctionKey, nil) != nil
        let picture = named ? CIImage(cvPixelBuffer: frame.picture) : CIImage(cvPixelBuffer: frame.picture, options: [.colorSpace: CGColorSpace(name: CGColorSpace.sRGB)!])
        let data = Self.paint.jpegRepresentation(
            of: picture, colorSpace: CGColorSpace(name: CGColorSpace.sRGB)!,
            options: [kCGImageDestinationLossyCompressionQuality as CIImageRepresentationOption: 0.92])
        jpegs[frame.at] = data
        return data
    }
    private func readOn(_ shown: () -> Frame?) -> Frame? {
        while !ended {
            read()
            if let frame = shown() { return frame }
            if newest > limit { return nil }
        }
        return shown()
    }
    private func begin(_ time: Double) {
        reader?.cancelReading()
        reader = nil
        ended = true
        guard let new = try? AVAssetReader(asset: asset) else { return }
        let out = AVAssetReaderTrackOutput(
            track: track,
            outputSettings: [
                kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_420YpCbCr8BiPlanarVideoRange,
                kCVPixelBufferWidthKey as String: Int(size.width), kCVPixelBufferHeightKey as String: Int(size.height),
                kCVPixelBufferIOSurfacePropertiesKey as String: [:] as [String: Any],
            ])
        out.alwaysCopiesSampleData = false
        new.add(out)
        new.timeRange = CMTimeRange(start: CMTime(seconds: time, preferredTimescale: 600), duration: .positiveInfinity)
        guard new.startReading() else { return }
        (reader, output, newest, first, ended) = (new, out, time - 1, -1, false)
    }
    private func read() {
        guard let sample = output.flatMap(waiting), let picture = CMSampleBufferGetImageBuffer(sample) else {
            ended = true
            if first >= 0, let i = kept.lastIndex(where: { $0.at == newest }) { kept[i].until = .infinity }
            return
        }
        let at = CMSampleBufferGetPresentationTimeStamp(sample).seconds
        if first < 0 { first = at } else if let i = kept.lastIndex(where: { $0.at == newest }) { kept[i].until = at }
        newest = at
        // Unknown until the next one comes: nobody is shown a frame that may already be over.
        kept.append(Frame(at: at, picture: picture, until: at))
        if kept.count > 48 { jpegs[kept.removeFirst().at] = nil }
    }
}
