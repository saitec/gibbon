//  Chip.swift
//  Hands a whole film to the graphics chip, through the Rust in Draw/. When it can't paint a film, the page does it, as always.

import AVFoundation

#if CHIP
    @_silgen_name("gibbon_draw") nonisolated private func gibbon_draw(
        _ plan: UnsafePointer<CChar>, _ screen: UnsafePointer<CChar>, _ camera: UnsafePointer<CChar>, _ lead: Double, _ to: UnsafePointer<CChar>,
        _ w: Int32, _ h: Int32, _ fps: Int32, _ frames: Int32, _ tick: @convention(c) (UnsafeMutableRawPointer?, Int32) -> Bool,
        _ whose: UnsafeMutableRawPointer?, _ why: UnsafeMutablePointer<CChar>, _ room: Int
    ) -> Int32
#endif

@MainActor
enum Chip {
    /// For comparing the two ways: GIBBON_DRAW=page leaves the chip out of it.
    static var off = ProcessInfo.processInfo.environment["GIBBON_DRAW"] == "page"

    static func can(_ layout: FilmLayout) -> Bool {
        #if CHIP
            return !off && layout.plan != nil
        #else
            return false
        #endif
    }

    /// Where the drawing has got to. Read here, written over there.
    nonisolated private final class Count: @unchecked Sendable {
        private let lock = NSLock()
        private var frame = 0, stop = false
        var now: Int { lock.withLock { frame } }
        func end() { lock.withLock { stop = true } }
        func at(_ new: Int) -> Bool { lock.withLock { frame = new; return !stop } }
    }

    /// True when the pictures are in `url`. False when the page has to draw them.
    static func draw(_ layout: FilmLayout, take: Take, fps: Int32, frames: Int, to url: URL, progress: (Double) -> Void) async throws -> Bool {
        #if CHIP
            guard can(layout), frames > 0, let plan = layout.plan else { return false }
            let count = Count(), size = (Int32(layout.width), Int32(layout.height)), lead = take.cameraLead
            let screen = take.movie.path, camera = take.camera?.path ?? "", to = url.path
            #if DEBUG
                // For test/draw.sh, which draws the same film again without the app.
                if let keep = ProcessInfo.processInfo.environment["GIBBON_PLAN"] {
                    try? [plan, screen, camera, "\(lead)", "\(size.0)", "\(size.1)", "\(fps)", "\(frames)"].joined(separator: "\n").write(toFile: keep, atomically: true, encoding: .utf8)
                }
            #endif
            // It waits for the encoder, so it gets a thread of its own and not one of Swift's.
            let work = Task {
                await withCheckedContinuation { (done: CheckedContinuation<(Int32, String), Never>) in
                    DispatchQueue.global(qos: .userInitiated).async {
                        var why = [CChar](repeating: 0, count: 400)
                        let answer = gibbon_draw(
                            plan, screen, camera, lead, to, size.0, size.1, fps, Int32(frames),
                            { Unmanaged<Count>.fromOpaque($0!).takeUnretainedValue().at(Int($1)) }, Unmanaged.passUnretained(count).toOpaque(), &why, why.count)
                        withExtendedLifetime(count) {}
                        done.resume(returning: (answer, String(cString: why)))
                    }
                }
            }
            let watch = AsyncStream<Void> { tell in
                Task { _ = await work.value; tell.finish() }
                Task { while !work.isCancelled, count.now < frames { tell.yield(); try? await Task.sleep(for: .milliseconds(60)) } }
            }
            let (answer, why) = await withTaskCancellationHandler {
                for await _ in watch { progress(Double(count.now) / Double(frames)) }
                return await work.value
            } onCancel: { count.end() }
            try Task.checkCancellation()
            if answer != 0 {
                NSLog("Gibbon draws this film with the page: \(why)")
                try? FileManager.default.removeItem(at: url)
                return false
            }
            return true
        #else
            return false
        #endif
    }
}
