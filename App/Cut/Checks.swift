//  Checks.swift
//  Debug only. `Gibbon --check [rounds] [group]` runs every case in a throwaway home folder, with a camera that misbehaves on purpose.
//  test/checks.sh starts it. Add a case for every bug anyone reports, before fixing it.

#if DEBUG
    import AVFoundation
    import AppKit
    import WebKit

    /// A camera made of code. `trouble` is what goes wrong.
    nonisolated final class FakeLens: CameraLens, @unchecked Sendable {
        enum Trouble: Sendable { case none, slow, busy, needsMain, pulled, pulledEmpty, neverAnswers, neverAnswersButWrote, emptyFile, junkFile, twice, tall }
        let trouble: Trouble
        /// What happened, in order. The order of the last two is the bug that froze Gibbon.
        private let book = NSLock()
        private var _notes: [String] = []
        var notes: [String] { book.withLock { _notes } }
        private func note(_ text: String) { book.withLock { _notes.append(text) } }
        /// Stands in for the lock inside AVCaptureSession: closing holds it while it waits for the main thread, and so does an attached mirror.
        private let inner = NSLock()
        @MainActor private var attached = false
        @MainActor private var ended: (@Sendable (String?) -> Void)?
        @MainActor private var url: URL?

        init(_ trouble: Trouble = .none) { self.trouble = trouble }
        func open() throws {
            note("open")
            if trouble == .slow { Thread.sleep(forTimeInterval: 0.25) }
            if trouble == .busy { throw CutError("The camera is busy in another app.") }
        }
        func close() {
            inner.lock()
            if trouble == .needsMain { DispatchQueue.main.sync {} }
            note("close")
            inner.unlock()
        }
        @MainActor func mirror() -> CALayer? {
            attached = true
            return CALayer()
        }
        @MainActor func letGo() {
            if attached { inner.withLock {} }
            attached = false
            note("letGo")
        }
        @MainActor func record(to url: URL, ended: @escaping @Sendable (String?) -> Void) {
            self.url = url
            self.ended = ended
            note("record")
            if trouble == .pulled || trouble == .pulledEmpty {
                Task {
                    try? await Task.sleep(for: .milliseconds(60))
                    if trouble == .pulled { write() }
                    ended("The camera was unplugged.")
                }
            }
        }
        @MainActor func pause(_ now: Bool) { note(now ? "pause" : "go on") }
        @MainActor func stop() {
            note("stop")
            switch trouble {
            case .neverAnswers: return
            case .neverAnswersButWrote: write()
            case .emptyFile:
                FileManager.default.createFile(atPath: url!.path, contents: Data())
                ended?(nil)
            case .junkFile:
                try? Data(repeating: 7, count: 90_000).write(to: url!)
                ended?("The disk is full.")
            case .pulled, .pulledEmpty: return
            case .twice:
                write()
                ended?(nil)
                ended?(nil)
            default:
                write()
                ended?(nil)
            }
        }
        @MainActor private func write() { try? FileManager.default.copyItem(at: Checks.clip(tall: trouble == .tall), to: url!) }
    }

    @MainActor
    enum Checks {
        private static var good = 0, bad: [String] = [], only: String?, group = ""
        static let work = FileManager.default.temporaryDirectory.appendingPathComponent("gibbon-checks-\(ProcessInfo.processInfo.processIdentifier)", isDirectory: true)
        private static var clips: [Bool: URL] = [:]
        static func clip(tall: Bool) -> URL { clips[tall]! }

        // MARK: Running

        static func run() async -> Bool {
            let home = Brand.folder.path
            guard ProcessInfo.processInfo.environment["CFFIXED_USER_HOME"] != nil, home.contains("/gibbon-home"),
                Bundle.main.bundleIdentifier?.contains(".check.") == true
            else {
                print("Refused: this deletes recordings, so it only runs in a throwaway home, under its own name. Use test/checks.sh.")
                return false
            }
            let a = CommandLine.arguments, at = a.firstIndex(of: "--check")!
            let rounds = a.count > at + 1 ? Int(a[at + 1]) ?? 1 : 1
            only = a.count > at + 2 ? a[at + 2] : nil
            try? FileManager.default.createDirectory(at: work, withIntermediateDirectories: true)
            defer { try? FileManager.default.removeItem(at: work) }
            Watch.start()
            clips[false] = try! await movie(320, 180, seconds: 1)
            clips[true] = try! await movie(180, 320, seconds: 1)
            if let only, !groups.contains(where: { $0.0 == only }) { print("FAIL there is no group called \(only)"); return false }
            setvbuf(stdout, nil, _IOLBF, 0)
            for round in 1...rounds {
                let before = good, broken = bad.count, began = Date()
                if rounds == 1 || round == 1 { print("Round \(round)") }
                // Drawing every look twice takes minutes, so those only run when they're asked for. `chip` does a few of them every time.
                for (name, cases) in groups where only == nil ? !name.hasPrefix("drawn") : only == name {
                    group = name
                    await cases()
                }
                print("round \(round): \(good - before) passed, \(bad.count - broken) failed, \(String(format: "%.1f", Date().timeIntervalSince(began))) s, longest the window stood still: \(Watch.longest()) ms")
            }
            await one("the main thread never stood still for a second", in: "camera") { Watch.worst < 1000 }
            if !bad.isEmpty { print("\nFailed:\n- " + Array(Set(bad)).sorted().joined(separator: "\n- ")) }
            return bad.isEmpty
        }
        private static let groups: [(String, () async -> Void)] = [
            ("format", format), ("camera", camera), ("screen", screen), ("facecam", facecam), ("shelf", shelf), ("cut", cut), ("templates", templates),
            ("cutter", cutter), ("chip", chip), ("review", review), ("home", home), ("links", links), ("words", words), ("skills", skills), ("ship", ship), ("card", card), ("pass", pass),
            ("agents", agents), ("drawn-1", { await drawing(0) }), ("drawn-2", { await drawing(1) }), ("drawn-3", { await drawing(2) }), ("drawn-4", { await drawing(3) }),
            ("notch", { for (name, work) in NotchChecks.all { await one(name, work) } }),
            ("setup", { for (name, work) in PassChecks.all { await one(name, work) } }),
        ]
        /// A case that hangs is a case that fails.
        private static func one(_ name: String, in place: String? = nil, limit: Double = 25, _ work: @escaping () async throws -> Bool) async {
            var passed: Bool?
            var why = ""
            let job = Task {
                do { passed = try await work() } catch {
                    why = " (\(error.localizedDescription))"
                    passed = false
                }
            }
            _ = Watch.since()
            let until = Date().addingTimeInterval(limit)
            while passed == nil, Date() < until { try? await Task.sleep(for: .milliseconds(3)) }
            if passed == nil {
                job.cancel()
                why = " (it never came back)"
            }
            let took = Date().timeIntervalSince(until.addingTimeInterval(-limit)); if took > 8 { print("slow \(place ?? group): \(name) took \(Int(took)) s") }
            let fine = passed == true, still = Watch.since()
            if still > 300 { print("slow \(place ?? group): \(name) held the window \(still) ms") }
            if FrameReader.stuck > 0, place ?? group != "cutter" || !name.hasPrefix("forty") { print("slow \(place ?? group): \(name) gave up \(FrameReader.stuck) reads"); FrameReader.stuck = 0 }
            if fine { good += 1 } else { bad.append("\(place ?? group): \(name)\(why)") }
            if !fine || good <= 400 { print(fine ? "pass" : "FAIL", "\(place ?? group): \(name)\(why)") }
        }
        private static func fails(_ work: () async throws -> Void) async -> Bool { do { try await work() } catch { return true }; return false }
        private static func until(_ seconds: Double = 5, _ done: () -> Bool) async -> Bool {
            let end = Date().addingTimeInterval(seconds)
            while Date() < end { if done() { return true }; try? await Task.sleep(for: .milliseconds(4)) }
            return done()
        }
        /// Notices when the main thread stops answering, which is what a beach ball is.
        nonisolated enum Watch {
            private static let lock = NSLock()
            nonisolated(unsafe) private static var recent = 0, all = 0, lately = 0
            static var worst: Int { lock.withLock { all } }
            static func longest() -> Int { lock.withLock { defer { recent = 0 }; return recent } }
            static func since() -> Int { lock.withLock { defer { lately = 0 }; return lately } }
            static func start() {
                Thread.detachNewThread {
                    while true {
                        let began = Date(), answered = DispatchSemaphore(value: 0)
                        DispatchQueue.main.async { answered.signal() }
                        var back = answered.wait(timeout: .now() + 0.4)
                        // GIBBON_STALL is a folder for a picture of the main thread while it is stuck.
                        if back == .timedOut, let to = ProcessInfo.processInfo.environment["GIBBON_STALL"] {
                            let look = Process()
                            look.executableURL = URL(fileURLWithPath: "/usr/bin/sample")
                            look.arguments = ["\(getpid())", "1", "5", "-mayDie", "-file", "\(to)/\(Int(began.timeIntervalSince1970 * 1000)).txt"]
                            look.standardOutput = FileHandle.nullDevice; look.standardError = FileHandle.nullDevice
                            try? look.run()
                        }
                        if back == .timedOut { back = answered.wait(timeout: .now() + 20) }
                        if back == .timedOut {
                            print("FAIL the app froze: the main thread did not answer for 20 seconds")
                            fflush(stdout)
                            exit(9)
                        }
                        let ms = Int(Date().timeIntervalSince(began) * 1000)
                        lock.withLock { recent = max(recent, ms); all = max(all, ms); lately = max(lately, ms) }
                        Thread.sleep(forTimeInterval: 0.01)
                    }
                }
            }
        }

        // MARK: Made-up footage

        nonisolated static func frame(_ w: Int, _ h: Int, at time: Double, shade: UInt8) -> CMSampleBuffer? {
            var pixels: CVPixelBuffer?
            CVPixelBufferCreate(nil, w, h, kCVPixelFormatType_32BGRA, [kCVPixelBufferIOSurfacePropertiesKey: [:]] as CFDictionary, &pixels)
            guard let pixels else { return nil }
            CVPixelBufferLockBaseAddress(pixels, [])
            memset(CVPixelBufferGetBaseAddress(pixels)!, Int32(shade), CVPixelBufferGetDataSize(pixels))
            CVPixelBufferUnlockBaseAddress(pixels, [])
            var about: CMFormatDescription?
            CMVideoFormatDescriptionCreateForImageBuffer(allocator: nil, imageBuffer: pixels, formatDescriptionOut: &about)
            var timing = CMSampleTimingInfo(
                duration: CMTime(value: 1, timescale: 30), presentationTimeStamp: CMTime(seconds: time, preferredTimescale: 600), decodeTimeStamp: .invalid)
            var out: CMSampleBuffer?
            CMSampleBufferCreateReadyWithImageBuffer(allocator: nil, imageBuffer: pixels, formatDescription: about!, sampleTiming: &timing, sampleBufferOut: &out)
            return out
        }
        nonisolated static func sound(at time: Double, channels: UInt32 = 1) -> CMSampleBuffer? {
            let count = 1600
            var about = AudioStreamBasicDescription(
                mSampleRate: 48000, mFormatID: kAudioFormatLinearPCM, mFormatFlags: kAudioFormatFlagIsSignedInteger | kAudioFormatFlagIsPacked,
                mBytesPerPacket: 2 * channels, mFramesPerPacket: 1, mBytesPerFrame: 2 * channels, mChannelsPerFrame: channels, mBitsPerChannel: 16, mReserved: 0)
            var kind: CMAudioFormatDescription?
            CMAudioFormatDescriptionCreate(
                allocator: nil, asbd: &about, layoutSize: 0, layout: nil, magicCookieSize: 0, magicCookie: nil, extensions: nil, formatDescriptionOut: &kind)
            var block: CMBlockBuffer?
            let size = count * 2 * Int(channels)
            CMBlockBufferCreateWithMemoryBlock(
                allocator: nil, memoryBlock: nil, blockLength: size, blockAllocator: nil, customBlockSource: nil, offsetToData: 0, dataLength: size, flags: 0,
                blockBufferOut: &block)
            guard let block, let kind else { return nil }
            CMBlockBufferFillDataBytes(with: 3, blockBuffer: block, offsetIntoDestination: 0, dataLength: size)
            var out: CMSampleBuffer?
            CMAudioSampleBufferCreateReadyWithPacketDescriptions(
                allocator: nil, dataBuffer: block, formatDescription: kind, sampleCount: count, presentationTimeStamp: CMTime(seconds: time, preferredTimescale: 48000),
                packetDescriptions: nil, sampleBufferOut: &out)
            return out
        }
        private static var count = 0
        static func place(_ kind: String = "mov") -> URL {
            count += 1
            return work.appendingPathComponent("\(count).\(kind)")
        }
        static func movie(_ w: Int, _ h: Int, seconds: Double) async throws -> URL {
            let url = place(), writer = CameraMovieWriter()
            try await Task.detached { try writer.setup(outputURL: url, width: w, height: h) }.value
            for i in 0..<Int(seconds * 30) {
                // The writer drops what comes too fast, the way it would with a real camera.
                if i > 0 { try await Task.sleep(for: .milliseconds(6)) }
                writer.writeVideoSample(frame(w, h, at: 50 + Double(i) / 30, shade: UInt8(i * 5 % 250))!)
            }
            guard await writer.finish() != nil else { throw CutError("the test movie did not write") }
            return url
        }
        /// A short take with the sound a Bluetooth headset sends: one channel, 16 kHz.
        static func headset() async throws -> URL {
            let voice = place("m4a")
            nonisolated func write() throws {
                let format = AVAudioFormat(standardFormatWithSampleRate: 16_000, channels: 1)!
                let file = try AVAudioFile(forWriting: voice, settings: [AVFormatIDKey: kAudioFormatMPEG4AAC, AVSampleRateKey: 16_000, AVNumberOfChannelsKey: 1])
                let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: 32_000)!; buffer.frameLength = 32_000
                for i in 0..<32_000 { buffer.floatChannelData![0][i] = 0.2 * sin(Float(i) * 0.17) }
                try file.write(from: buffer)
            }
            try await Task.detached { try write() }.value
            let both = AVMutableComposition(), url = place()
            for (file, kind) in [(AVURLAsset(url: try await movie(320, 180, seconds: 2)), AVMediaType.video), (AVURLAsset(url: voice), .audio)] {
                let track = try await file.loadTracks(withMediaType: kind)[0]
                try both.addMutableTrack(withMediaType: kind, preferredTrackID: kCMPersistentTrackID_Invalid)!
                    .insertTimeRange(CMTimeRange(start: .zero, duration: CMTime(seconds: 1.9, preferredTimescale: 600)), of: track, at: .zero)
                withExtendedLifetime(file) {}
            }
            try await AVAssetExportSession(asset: both, presetName: AVAssetExportPresetPassthrough)!.export(to: url, as: .mov)
            return url
        }
        private static func length(_ url: URL) async -> Double { ((try? await AVURLAsset(url: url).load(.duration).seconds) ?? 0) }
        private static func tracks(_ url: URL, _ kind: AVMediaType) async -> Int { ((try? await AVURLAsset(url: url).loadTracks(withMediaType: kind).count) ?? 0) }
        private static func near(_ a: Double, _ b: Double, _ by: Double = 0.12) -> Bool { abs(a - b) <= by }
        private static func said(_ text: String, gap: Double = 0.05, long: Double = 0.3) -> [RecordingTranscriptWord] {
            // "|" is a pause of a second.
            var out: [RecordingTranscriptWord] = [], t = 0.0
            for piece in text.split(separator: " ") {
                if piece == "|" { t += 1; continue }
                let json = "{\"text\":\"\(piece)\",\"start\":\(t),\"end\":\(t + long)}"
                if let word = try? JSONDecoder().decode(RecordingTranscriptWord.self, from: Data(json.utf8)) { out.append(word) }
                t += long + gap
            }
            return out
        }
        private static func session(_ clip: URL? = nil) throws -> RecordingSession {
            let made = try RecordingSessionStore.createSession()
            if let clip { try FileManager.default.copyItem(at: clip, to: made.screenURL) }
            return made
        }

        // MARK: The camera's picture

        private static func format() async {
            let link = [(736, 1280), (1080, 1920), (1088, 1920), (1280, 720), (1920, 1080), (1920, 1440), (3840, 2160)]
            let cases: [(String, [(Int, Int)], Int?)] = [
                ("Insta360 Link gets 1920 x 1080", link, 4), ("the order of the list does not matter", link.reversed(), 2),
                ("a MacBook camera gets 1920 x 1080", [(1920, 1080), (1280, 720), (1080, 1920), (1760, 1328), (640, 480), (1552, 1552)], 0),
                ("an old webcam gets its best", [(320, 240), (640, 480), (352, 288)], 1), ("4K only is still wide", [(1080, 1920), (3840, 2160)], 1),
                ("two big ones: the smaller", [(4096, 2160), (3840, 2160)], 1), ("tall only means leave it alone", [(1080, 1920)], nil),
                ("square is not wide", [(1552, 1552)], nil), ("no formats at all", [], nil), ("ultrawide beats tall", [(1080, 1920), (2560, 1080)], 1),
            ]
            for (name, list, want) in cases { await one(name) { AVCaptureDevice.widest(list.map { (width: $0.0, height: $0.1) }) == want } }
        }

        // MARK: A camera take, from key to film

        private struct Rig { let take: CameraTake, lens: FakeLens; let box: Box }
        private final class Box { var done: [RecordingSession] = [], told: [String] = [], lenses: [FakeLens] = [] }
        private static func rig(_ trouble: FakeLens.Trouble = .none, mirror: Bool = false) -> Rig {
            let take = CameraTake(), lens = FakeLens(trouble), box = Box()
            take.find = { lens }
            take.finished = { box.done.append($0) }
            take.tell = { box.told.append($0 + ": " + $1) }
            take.showsMirror = mirror
            take.patience = 0.4
            return Rig(take: take, lens: lens, box: box)
        }
        private static func settled(_ rig: Rig) async -> Bool {
            let idle = await until { rig.take.stage == .idle }
            let shut = await until { !rig.lens.notes.contains("record") || rig.lens.notes.contains("close") }
            return idle && shut
        }
        private static func full(_ rig: Rig) async -> Bool {
            rig.take.start()
            guard await until(5, { rig.take.stage == .recording }) else { return false }
            rig.take.stop()
            return await settled(rig)
        }
        private static func camera() async {
            await one("press, talk, press: one take comes out") { let r = rig(); return await full(r) && r.box.done.count == 1 && r.box.told.isEmpty }
            await one("pause stops the clock, and nothing else") {
                let r = rig(); r.take.start(); guard await until(5, { r.take.stage == .recording }) else { return false }
                r.take.pause(true); r.take.pause(true); let a = r.take.elapsed; try await Task.sleep(for: .milliseconds(200)); let b = r.take.elapsed; r.take.pause(false)
                try await Task.sleep(for: .milliseconds(60)); let c = r.take.elapsed; r.take.stop()
                return await settled(r) && a == b && c > b && c < b + 0.2 && r.box.done.count == 1 && r.lens.notes.filter { $0 == "pause" }.count == 1
            }
            await one("throw away leaves nothing behind") {
                let r = rig(), before = RecordingSessionStore.allSessions().count; r.take.start(); guard await until(5, { r.take.stage == .recording }) else { return false }
                r.take.drop(again: false); return await settled(r) && r.box.done.isEmpty && r.box.told.isEmpty && RecordingSessionStore.allSessions().count == before
            }
            await one("start over keeps only the second go") {
                let r = rig(), before = RecordingSessionStore.allSessions().count; var lenses = 0; r.take.find = { lenses += 1; return FakeLens() }
                r.take.start(); guard await until(5, { r.take.stage == .recording }) else { return false }
                r.take.drop(again: true); guard await until(5, { lenses == 2 && r.take.stage == .recording }) else { return false }
                r.take.stop(); guard await until(5, { r.take.stage == .idle }) else { return false }
                return r.box.done.count == 1 && RecordingSessionStore.allSessions().count == before + 1
            }
            await one("quitting never throws a take away by mistake") {
                let r = rig(); r.take.start(); guard await until(5, { r.take.stage == .recording }) else { return false }
                return await r.take.finish() != nil
            }
            await one("the level goes from quiet to loud") { Ear.loudness(-60) == 0 && Ear.loudness(-10) == 1 && Ear.loudness(-32) > 0.4 && Ear.loudness(-32) < 0.6 }
            await one("the picture lets go before the camera closes") { let r = rig(mirror: true); return await full(r) && r.lens.notes == ["open", "record", "stop", "letGo", "close"] }
            await one("a camera that needs the main thread to close does not freeze Gibbon") { let r = rig(.needsMain, mirror: true); return await full(r) && r.box.done.count == 1 }
            await one("the same, twenty times in a row") {
                for _ in 0..<20 { let r = rig(.needsMain, mirror: true); guard await full(r), r.box.done.count == 1 else { return false } }
                return true
            }
            await one("a Mac that never says what's plugged in is asked once, and nothing else waits") {
                let stuck = DispatchSemaphore(value: 0), before = Plugged.asked; Plugged.ask = { stuck.wait(); return .init() }; defer { Plugged.ask = Plugged.usual }
                let all = (0..<30).map { _ in Task { _ = await Plugged.look() } }; try await Task.sleep(for: .milliseconds(80))
                let r = rig(), fine = await full(r); let once = Plugged.asked == before + 1; stuck.signal(); for one in all { await one.value }; return fine && once
            }
            await one("the take is marked as a camera take") { let r = rig(); _ = await full(r); return r.box.done.first.map { Take(session: $0).isCamera } == true }
            await one("its size and length are written down") {
                let r = rig(); _ = await full(r); let m = r.box.done.first?.loadCaptureManifest()
                return m?.pixelWidth == 320 && m?.pixelHeight == 180 && near(m?.duration ?? 0, 1) && m?.includesMicrophone == true
            }
            await one("it is in the library") { let r = rig(); _ = await full(r); return RecordingSessionStore.allSessions().contains { $0.directoryURL.lastPathComponent == r.box.done.first?.directoryURL.lastPathComponent } }
            await one("a second press on start does nothing") { let r = rig(.slow); r.take.start(); r.take.start(); guard await until(5, { r.take.stage == .recording }) else { return false }; r.take.stop(); return await settled(r) && r.lens.notes.filter { $0 == "open" }.count == 1 }
            await one("a second press on stop does nothing") { let r = rig(); r.take.start(); guard await until(5, { r.take.stage == .recording }) else { return false }; r.take.stop(); r.take.stop(); r.take.stop(); return await settled(r) && r.box.done.count == 1 && r.lens.notes.filter { $0 == "stop" }.count == 1 }
            await one("stop before the camera is up leaves nothing behind") {
                let r = rig(.slow), before = RecordingSessionStore.allSessions().count
                r.take.start(); try await Task.sleep(for: .milliseconds(40)); r.take.stop()
                let shut = await until { r.lens.notes.last == "close" }
                return shut && r.take.stage == .idle && r.box.done.isEmpty && r.box.told.isEmpty && RecordingSessionStore.allSessions().count == before
            }
            await one("start, stop, start in a hurry records once, on the second camera") {
                let r = rig(.slow); var lenses: [FakeLens] = []
                r.take.find = { let l = FakeLens(.slow); lenses.append(l); return l }
                r.take.start(); try await Task.sleep(for: .milliseconds(30)); r.take.stop(); r.take.start()
                guard await until(5, { r.take.stage == .recording }) else { return false }
                r.take.stop(); guard await until(5, { r.take.stage == .idle }) else { return false }
                return r.box.done.count == 1 && lenses.count == 2 && !lenses[0].notes.contains("record")
            }
            await one("hammering the key forty times ends calm") {
                let r = rig(); r.take.find = { FakeLens() }
                for i in 0..<40 { r.take.isRunning ? r.take.stop() : r.take.start(); try await Task.sleep(for: .milliseconds(i % 7)) }
                if r.take.isRunning { _ = await until(2) { r.take.stage != .opening }; r.take.stop() }
                return await until { r.take.stage == .idle } && r.box.told.isEmpty
            }
            await one("the next take waits for the last camera to close") {
                let r = rig(); let a = FakeLens(.needsMain), b = FakeLens(); var turn = 0
                r.take.find = { turn += 1; return turn == 1 ? a : b }
                guard await full(r) else { return false }
                r.take.start(); guard await until(5, { r.take.stage == .recording }) else { return false }
                let fine = a.notes.last == "close"; r.take.stop(); return await until { r.take.stage == .idle } && fine
            }
            await one("a busy camera says so and leaves nothing") { let r = rig(.busy), n = RecordingSessionStore.allSessions().count; r.take.start(); return await until { !r.box.told.isEmpty } && r.take.stage == .idle && r.box.told[0].contains("busy") && RecordingSessionStore.allSessions().count == n }
            await one("no permission says so") { let r = rig(); r.take.find = { throw CutError("Allow both in System Settings.") }; r.take.start(); return await until { !r.box.told.isEmpty } && r.take.stage == .idle }
            await one("after an error the next take works") { let r = rig(); let ok = r.take.find; r.take.find = { throw CutError("no") }; r.take.start(); _ = await until { !r.box.told.isEmpty }; r.take.find = ok; return await full(r) && r.box.done.count == 1 }
            await one("a pulled cable keeps what was recorded") { let r = rig(.pulled); r.take.start(); return await until { r.box.done.count == 1 } && r.take.stage == .idle && r.box.told.isEmpty }
            await one("a pulled cable with nothing recorded says so") { let r = rig(.pulledEmpty); r.take.start(); return await until { !r.box.told.isEmpty } && r.box.done.isEmpty && r.take.stage == .idle }
            await one("a camera that never answers lets go of Gibbon") { let r = rig(.neverAnswers); r.take.start(); _ = await until { r.take.stage == .recording }; r.take.stop(); return await until { r.take.stage == .idle } && r.box.told.count == 1 }
            await one("a camera that never answers still gives up its footage") { let r = rig(.neverAnswersButWrote); return await full(r) && r.box.done.count == 1 }
            await one("a camera that answers twice makes one take") { let r = rig(.twice); _ = await full(r); try await Task.sleep(for: .milliseconds(80)); return r.box.done.count == 1 }
            await one("an empty file is cleaned up") { let r = rig(.emptyFile), n = RecordingSessionStore.allSessions().count; _ = await full(r); return r.box.told.count == 1 && RecordingSessionStore.allSessions().count == n }
            await one("a file that will not open is kept, never deleted") { let r = rig(.junkFile), n = RecordingSessionStore.allSessions().count; _ = await full(r); return r.box.told.count == 1 && RecordingSessionStore.allSessions().count == n + 1 }
            await one("quitting mid take saves it first") { let r = rig(); r.take.start(); _ = await until { r.take.stage == .recording }; let s = await r.take.finish(); return s != nil && s?.loadCaptureManifest() != nil && r.box.done.isEmpty }
            await one("quitting while the camera opens does not wait") { let r = rig(.slow); r.take.start(); try await Task.sleep(for: .milliseconds(20)); let t = Date(); let s = await r.take.finish(); return s == nil && Date().timeIntervalSince(t) < 0.2 }
            await one("quitting while it saves waits for the save") { let r = rig(); r.take.start(); _ = await until { r.take.stage == .recording }; r.take.stop(); let s = await r.take.finish(); return s != nil }
            await one("quitting with a dead camera still quits") { let r = rig(.neverAnswers); r.take.start(); _ = await until { r.take.stage == .recording }; _ = await r.take.finish(); return r.take.stage == .idle }
            await one("quitting with no take does nothing") { await rig().take.finish() == nil }
            await one("a tall camera is saved as it is, and says it is tall") { let r = rig(.tall); _ = await full(r); let m = r.box.done.first?.loadCaptureManifest(); return m?.pixelWidth == 180 && m?.pixelHeight == 320 }
        }

        // MARK: The screen recorder's file

        private static func screen() async {
            func shoot(_ seconds: Double, w: Int = 320, h: Int = 200, system: Bool = false, mic: Bool = false, _ during: (Int, ScreenRecordingWriter) -> Void = { _, _ in }) async throws -> (ScreenRecordingWriterResult, URL) {
                let url = place(), writer = ScreenRecordingWriter()
                try writer.setupWriter(outputURL: url, videoWidth: w, videoHeight: h, includesSystemAudio: system, includesMicrophone: mic)
                for i in 0..<Int(seconds * 30) {
                    during(i, writer)
                    let t = 90 + Double(i) / 30
                    writer.writeVideoSample(frame(w, h, at: t, shade: UInt8(i * 3 % 250))!)
                    if system { writer.writeAudioSample(sound(at: t, channels: 2)!, kind: .system) }
                    if mic { writer.writeAudioSample(sound(at: t)!, kind: .microphone) }
                    try await Task.sleep(for: .milliseconds(w > 2000 ? 20 : 8))
                }
                return (await writer.finishWriting(), url)
            }
            await one("two seconds come out as two seconds") { let (r, u) = try await shoot(2); let got = await length(u); return r.fileIsUsable && r.error == nil && near(got, 2) }
            /// A window where nothing moves: one picture, then silence from macOS.
            func still(_ after: (ScreenRecordingWriter) -> Void = { _ in }, end: Double) async throws -> (ScreenRecordingWriterResult, URL) {
                let url = place(), writer = ScreenRecordingWriter()
                try writer.setupWriter(outputURL: url, videoWidth: 320, videoHeight: 200, includesSystemAudio: false, includesMicrophone: false)
                writer.writeVideoSample(frame(320, 200, at: 90, shade: 80)!); after(writer)
                return (await writer.finishWriting(at: CMTime(seconds: end, preferredTimescale: 600)), url)
            }
            func at(_ t: Double) -> CMTime { CMTime(seconds: t, preferredTimescale: 600) }
            await one("a window where nothing moves is kept, whole") { let (r, u) = try await still(end: 95); let got = await length(u); return r.fileIsUsable && r.error == nil && near(r.duration, 5) && near(got, 5, 0.2) }
            await one("a pause where nothing moves is cut out") { let (r, _) = try await still({ $0.pause(at: at(91)); $0.resume(at: at(94)) }, end: 96); return r.error == nil && near(r.duration, 3) }
            await one("stopped while paused, it ends at the pause") { let (r, _) = try await still({ $0.pause(at: at(92)) }, end: 99); return r.error == nil && near(r.duration, 2) }
            await one("a late picture from the pause doesn't break the file") { let (r, _) = try await still({ $0.pause(at: at(91)); $0.resume(at: at(93)); $0.writeVideoSample(frame(320, 200, at: 92.9, shade: 9)!); $0.writeVideoSample(frame(320, 200, at: 93.5, shade: 9)!) }, end: 94); return r.error == nil && near(r.duration, 2) }
            await one("with a microphone") { let (r, u) = try await shoot(1, mic: true); let got = await tracks(u, .audio); return r.error == nil && got == 1 }
            await one("with the Mac's sound and a microphone") { let (r, u) = try await shoot(1, system: true, mic: true); let got = await tracks(u, .audio); return r.error == nil && got == 2 }
            await one("a pause is cut out") { let (r, u) = try await shoot(3) { i, w in if i == 30 { w.pause() }; if i == 60 { w.resume() } }; let got = await length(u); return r.error == nil && near(got, 2, 0.2) }
            await one("two pauses are cut out") { let (r, u) = try await shoot(4) { i, w in if i == 20 || i == 70 { w.pause() }; if i == 50 || i == 100 { w.resume() } }; let got = await length(u); return r.error == nil && near(got, 2, 0.25) }
            await one("pause twice, resume once") { let (r, u) = try await shoot(2) { i, w in if i == 15 || i == 20 { w.pause() }; if i == 45 { w.resume() } }; let got = await length(u); return r.error == nil && near(got, 1, 0.2) }
            await one("pause, resume, pause with no frame between is one pause") { let (r, u) = try await shoot(3) { i, w in if i == 30 { w.pause() }; if i == 45 { w.resume(); w.pause() }; if i == 60 { w.resume() } }; let got = await length(u); return r.error == nil && near(got, 2, 0.2) }
            await one("stopping while paused keeps the rest") { let (r, u) = try await shoot(2) { i, w in if i == 30 { w.pause() } }; let got = await length(u); return r.fileIsUsable && near(got, 1, 0.15) }
            await one("resume without a pause is harmless") { let (r, u) = try await shoot(1) { i, w in if i == 10 { w.resume() } }; let got = await length(u); return r.error == nil && near(got, 1) }
            await one("no frames at all is not a recording") { let (r, _) = try await shoot(0); return !r.fileIsUsable && r.error == nil }
            await one("sound before the first picture is left out") {
                let url = place(), w = ScreenRecordingWriter()
                try w.setupWriter(outputURL: url, videoWidth: 320, videoHeight: 200, includesSystemAudio: false, includesMicrophone: true)
                for i in 0..<10 { w.writeAudioSample(sound(at: 80 + Double(i) / 30)!, kind: .microphone) }
                for i in 0..<30 { w.writeVideoSample(frame(320, 200, at: 90 + Double(i) / 30, shade: 9)!); try await Task.sleep(for: .milliseconds(2)) }
                let r = await w.finishWriting(); let got = await length(url); return r.error == nil && near(got, 1)
            }
            await one("cancel leaves no file") {
                let url = place(), w = ScreenRecordingWriter()
                try w.setupWriter(outputURL: url, videoWidth: 320, videoHeight: 200, includesSystemAudio: false, includesMicrophone: false)
                for i in 0..<10 { w.writeVideoSample(frame(320, 200, at: 1 + Double(i) / 30, shade: 9)!) }
                await w.cancel(); return !FileManager.default.fileExists(atPath: url.path)
            }
            await one("finishing twice comes back both times") {
                let url = place(), w = ScreenRecordingWriter()
                try w.setupWriter(outputURL: url, videoWidth: 320, videoHeight: 200, includesSystemAudio: false, includesMicrophone: false)
                for i in 0..<20 { w.writeVideoSample(frame(320, 200, at: 1 + Double(i) / 30, shade: 9)!); try await Task.sleep(for: .milliseconds(2)) }
                let a = await w.finishWriting(), b = await w.finishWriting(); return a.fileIsUsable && !b.fileIsUsable
            }
            await one("one writer can record again and again") {
                let w = ScreenRecordingWriter()
                for _ in 0..<4 {
                    let url = place(); try w.setupWriter(outputURL: url, videoWidth: 320, videoHeight: 200, includesSystemAudio: false, includesMicrophone: false)
                    for i in 0..<15 { w.writeVideoSample(frame(320, 200, at: 1 + Double(i) / 30, shade: 9)!); try await Task.sleep(for: .milliseconds(2)) }
                    guard await w.finishWriting().fileIsUsable, near(await length(url), 0.5) else { return false }
                }
                return true
            }
            await one("a 5K screen") { let (r, u) = try await shoot(0.6, w: 5120, h: 2880); let got = await length(u); return r.error == nil && r.fileIsUsable && got > 0.2 }
            await one("a tall window") { let (r, u) = try await shoot(0.5, w: 400, h: 1200); let got = await length(u); return r.error == nil && got > 0.3 }
            await one("a folder that is not there fails at the start, not at the end") {
                await fails { try ScreenRecordingWriter().setupWriter(outputURL: work.appendingPathComponent("gone/x.mov"), videoWidth: 320, videoHeight: 200, includesSystemAudio: false, includesMicrophone: false) }
            }
            await one("a crash after five seconds leaves most of it playable") {
                let url = place(); var w: ScreenRecordingWriter? = ScreenRecordingWriter()
                try w!.setupWriter(outputURL: url, videoWidth: 320, videoHeight: 200, includesSystemAudio: false, includesMicrophone: false)
                for i in 0..<150 { w!.writeVideoSample(frame(320, 200, at: 1 + Double(i) / 30, shade: UInt8(i))!); try await Task.sleep(for: .milliseconds(4)) }
                try await Task.sleep(for: .milliseconds(300))
                let copy = place(); try FileManager.default.copyItem(at: url, to: copy)   // what the disk would hold if Gibbon died now
                let long = await length(copy); await w!.cancel(); w = nil; return long >= 1.9
            }
        }
        private static func facecam() async {
            func shoot(_ seconds: Double, _ during: (Int, CameraMovieWriter) -> Void = { _, _ in }) async throws -> (CameraRecordingResult?, URL) {
                let url = place(), w = CameraMovieWriter(); try w.setup(outputURL: url, width: 320, height: 180)
                for i in 0..<Int(seconds * 30) { during(i, w); w.writeVideoSample(frame(320, 180, at: 7 + Double(i) / 30, shade: 60)!); try await Task.sleep(for: .milliseconds(10)) }
                return (await w.finish(), url)
            }
            await one("a second comes out as a second, with its size") { let (r, u) = try await shoot(1); let got = await length(u); return r?.pixelWidth == 320 && near(r?.firstFrameUptime ?? 0, 7, 0.01) && near(got, 1) }
            await one("a pause is cut out") { let (r, u) = try await shoot(3) { i, w in if i == 30 { w.pause() }; if i == 60 { w.resume() } }; let got = await length(u); return r != nil && near(got, 2, 0.2) }
            await one("three pauses are cut out") { let (r, u) = try await shoot(4) { i, w in if i % 40 == 20 { w.pause() }; if i % 40 == 35 { w.resume() } }; let got = await length(u); return r != nil && near(got, 2.5, 0.25) }
            await one("pause, resume, pause with no frame between is one pause") { let (r, u) = try await shoot(3) { i, w in if i == 30 { w.pause() }; if i == 45 { w.resume(); w.pause() }; if i == 60 { w.resume() } }; let got = await length(u); return r != nil && near(got, 2, 0.2) }
            await one("the face and the screen stay together after a pause") {
                let a = try await shoot(3) { i, w in if i == 30 { w.pause() }; if i == 60 { w.resume() } }.1, url = place(), w = ScreenRecordingWriter()
                try w.setupWriter(outputURL: url, videoWidth: 320, videoHeight: 180, includesSystemAudio: false, includesMicrophone: false)
                for i in 0..<90 { if i == 30 { w.pause() }; if i == 60 { w.resume() }; w.writeVideoSample(frame(320, 180, at: 7 + Double(i) / 30, shade: 60)!); try await Task.sleep(for: .milliseconds(10)) }
                _ = await w.finishWriting(); let x = await length(a), y = await length(url); return near(x, y, 0.07)
            }
            await one("no picture means no file") { let (r, u) = try await shoot(0); return r == nil && !FileManager.default.fileExists(atPath: u.path) }
            await one("cancel leaves no file") { let url = place(), w = CameraMovieWriter(); try w.setup(outputURL: url, width: 320, height: 180); w.writeVideoSample(frame(320, 180, at: 1, shade: 1)!); await w.cancel(); return !FileManager.default.fileExists(atPath: url.path) }
            await one("pictures with nowhere to go are dropped quietly") { let w = CameraMovieWriter(); w.writeVideoSample(frame(320, 180, at: 1, shade: 1)!); return await w.finish() == nil }
        }

        // MARK: Keeping recordings

        private static func shelf() async {
            await one("two takes in the same second get their own folders") { let a = try session(), b = try session(); return a != b }
            await one("a manifest comes back as it was") { let s = try session(clip(tall: false)); var m = CaptureManifest(); m.duration = 4.2; m.pixelWidth = 1920; try s.writeCaptureManifest(m); return s.loadCaptureManifest()?.duration == 4.2 && s.loadCaptureManifest()?.pixelWidth == 1920 }
            await one("a broken manifest does not take Gibbon down") { let s = try session(); try Data("{oops".utf8).write(to: s.directoryURL.appendingPathComponent("capture.json")); return s.loadCaptureManifest() == nil }
            await one("a folder that is not a recording is ignored") { let odd = RecordingSessionStore.recordingsDirectory.appendingPathComponent("holiday"); try FileManager.default.createDirectory(at: odd, withIntermediateDirectories: true); defer { try? FileManager.default.removeItem(at: odd) }; return !RecordingSessionStore.allSessions().contains { $0.directoryURL.lastPathComponent == "holiday" } }
            await one("an interrupted take is found again at the next launch") {
                let s = try session(clip(tall: false)); RecordingRecoveryCoordinator.quiet = true
                RecordingRecoveryCoordinator.recoverInterruptedRecordings()
                return await until(10) { s.loadCaptureManifest() != nil } && near(s.loadCaptureManifest()?.duration ?? 0, 1)
            }
            await one("footage that will not open is never deleted") {
                let s = try session(); try Data(repeating: 1, count: 9000).write(to: s.screenURL)
                RecordingRecoveryCoordinator.recoverInterruptedRecordings(); try await Task.sleep(for: .milliseconds(500))
                return FileManager.default.fileExists(atPath: s.screenURL.path)
            }
            await one("a take knows its size and length") { let t = Take(session: try session(clip(tall: true))); let z = try await t.size(of: t.movie); let got = try await t.duration(); return z == CGSize(width: 180, height: 320) && near(got, 1) }
            await one("a take with no picture says so") { let t = Take(session: try session()); return await fails { _ = try await t.size(of: t.movie) } }
        }

        // MARK: Quick Edit's scissors

        private static func cut() async {
            func kept(_ text: String) -> [String] { let w = said(text); return QuickCut.phrases(w).map { p in (p.first...p.last).map { w[$0].displayText }.joined(separator: " ") } }
            func all(_ text: String) -> String { kept(text).joined(separator: " ") }
            await one("ums go") { all("This um is uh the plan.") == "This is the plan." }
            await one("capital ums with commas go") { all("Um, this is the plan.") == "this is the plan." }
            await one("a word said twice is said once") { all("We we ship it on Friday.") == "we ship it on Friday." }
            await one("a restart keeps the last try") { all("we can ship we can ship it on Friday.") == "we can ship it on Friday." }
            await one("a four word restart keeps the last try") { all("so what we do so what we do is simple math.") == "so what we do is simple math." }
            await one("very very stays, people mean it") { all("It is very very good today.") == "It is very very good today." }
            await one("no no stays") { all("No no that is wrong.") == "No no that is wrong." }
            await one("a pause splits, and the silence is gone") { kept("This is one thing | and this is another.") == ["This is one thing", "and this is another."] }
            await one("full stops split") { kept("One idea here. Two ideas here.").count == 2 }
            await one("okay so on its own goes") { all("Okay so | the plan is simple.") == "the plan is simple." }
            await one("a false start goes") { all("I think | the plan is simple.") == "the plan is simple." }
            await one("a short full sentence stays") { all("It works. | Now look at this one.") == "It works. Now look at this one." }
            await one("nothing said gives nothing") { kept("").isEmpty }
            await one("only ums gives nothing") { kept("um uh um er").isEmpty }
            let long = (0..<40).map { "Point \($0) is about brands and orders." }.joined(separator: " ")
            for want in [15.0, 30, 60] {
                await one("best \(Int(want)) seconds fits") { let w = said(long), p = QuickCut.shorten(QuickCut.phrases(w), w, to: want); return p.reduce(0) { $0 + QuickCut.length($1, w) } <= want && p.count > 2 }
            }
            await one("the first and last sentence always stay") { let w = said(long), all = QuickCut.phrases(w), p = QuickCut.shorten(all, w, to: 15); return p.first == all.first && p.last == all.last }
            await one("order never changes") { let w = said(long), p = QuickCut.shorten(QuickCut.phrases(w), w, to: 30); return p.map(\.first) == p.map(\.first).sorted() }
            await one("a short take is not shortened") { let w = said("One thing. Two things."), p = QuickCut.phrases(w); return QuickCut.shorten(p, w, to: 60) == p }
            await one("every word index in the film is real") {
                let w = said(long), f = QuickCut.film(words: w, presses: [], camera: false, face: true, look: "pop", shape: "9:16", seconds: 0)
                let pairs = (f["scenes"] as! [[String: Any]]).flatMap { $0["say"] as! [[Int]] }
                return !pairs.isEmpty && pairs.allSatisfy { $0[0] <= $0[1] && $0[0] >= 0 && $0[1] < w.count } && f["aspect"] as? String == "9:16" && f["template"] as? String == "pop"
            }
            await one("a click zooms the screen where it happened") {
                let w = said("Click this button here now."), f = QuickCut.film(words: w, presses: [.init(time: 0.8, x: 0.3, y: 0.7)], camera: false, face: false, look: nil, shape: "16:9", seconds: 0)
                return ((f["scenes"] as! [[String: Any]])[0]["focus"] as? [Double]) == [0.3, 0.7]
            }
            await one("a camera take is never zoomed like a screen") {
                let f = QuickCut.film(words: said(long), presses: [.init(time: 0.8, x: 0.3, y: 0.7)], camera: true, face: false, look: nil, shape: "16:9", seconds: 0)
                return (f["scenes"] as! [[String: Any]]).allSatisfy { $0["kind"] as? String == "camera" && $0["focus"] == nil }
            }
            await one("one word is still a film") { !((QuickCut.film(words: said("Hello"), presses: [], camera: true, face: false, look: nil, shape: "1:1", seconds: 0)["scenes"] as! [Any]).isEmpty) }
        }

        // MARK: Templates

        private static func templates() async {
            for kind in EditKind.allCases {
                await one("\(kind.name) has plenty to choose from") { Template.of(kind).count >= [EditKind.quick: 40, .agentic: 90, .immersive: 6][kind]! }
                await one("every \(kind.name) template has a moving card") {
                    Template.of(kind).allSatisfy { t in Bundle.main.url(forResource: t.card.id, withExtension: "webp", subdirectory: "Previews/\(t.card.group)").map { CGImageSourceGetCount(CGImageSourceCreateWithURL($0 as CFURL, nil)!) > 6 } ?? false }
                }
                await one("\(kind.name) itself has a moving card") { Bundle.main.url(forResource: kind.rawValue, withExtension: "webp", subdirectory: "Previews/edits") != nil }
            }
            await one("no two share an id") { Set(Template.all.map(\.id)).count == Template.all.count }
            await one("no two in one edit share a name") { EditKind.allCases.allSatisfy { k in Set(Template.of(k).map(\.name)).count == Template.of(k).count } }
            await one("every look and style they name is real") { Template.all.allSatisfy { t in (t.look == nil || Look.all.contains { $0.id == t.look }) && (t.style == nil || EditStyle.named(t.style) != nil) } }
            await one("every world leaves the speaker alone") { Template.of(.immersive).allSatisfy { $0.brief.contains("Leave the speaker exactly as recorded") } }
            await one("a style's own look and depth are real") { EditStyle.all.allSatisfy { s in (s.look == nil || Look.all.contains { $0.id == s.look }) && (s.depth == nil || Depth(style: s.depth!) != nil) } }
            await one("every caption style has a moving card") { (Caption.all.map(\.id) + ["pick"]).allSatisfy { Bundle.main.url(forResource: $0, withExtension: "webp", subdirectory: "Previews/captions") != nil } }
            await one("every kind of music is there to play") { Bed.allCases.allSatisfy { $0 == .none || Bundle.main.url(forResource: "bed-" + $0.rawValue, withExtension: "m4a", subdirectory: "Sound") != nil } }
            await one("the first shelf is full of real things") { Template.starters.count == 16 }
            await one("every shelf has cards, and no two share an id") {
                let c = Cutter(take: Take(session: try session(clip(tall: false))))
                for kind in EditKind.allCases { c.kind = kind; let all = Shelf.of(kind).map { $0.cards(c) }; if all.contains(where: \.isEmpty) || Set(all.joined().map(\.id)).count != all.joined().count { return false } }
                return true
            }
            await one("search looks at what a style is for") { let c = Cutter(take: Take(session: try session(clip(tall: false)))); c.kind = .agentic; return Shelf.of(.agentic).flatMap { $0.cards(c) }.contains { $0.fits(["map"]) } && !Shelf.stories.cards(c).contains { $0.fits(["zzzz"]) } }
            await one("nothing is called Yours") { !Template.all.contains { ($0.name + $0.line).lowercased().contains("yours") } }
        }

        // MARK: Choosing and making

        private static func cutter() async {
            func fresh() throws -> Cutter { Cutter(take: Take(session: try session(clip(tall: false)))) }
            await one("picking an edit chooses its first template") { let c = try fresh(); c.pick(.quick); return c.picked && c.template == Template.of(.quick)[0] && c.look == c.template?.look }
            await one("changing the edit drops a template that no longer fits") { let c = try fresh(); c.pick(.agentic); c.pick(.quick); return c.template?.kind == .quick && c.style == nil }
            await one("a look chosen by hand wins over the template") { let c = try fresh(); c.pick(.agentic); c.look = "pop"; return c.template != nil && c.look == "pop" }
            await one("a world's words reach the director, and the person's come last") { let c = try fresh(); c.pick(.immersive); c.wish = "Make it blue."; return c.asked.hasPrefix(c.template!.brief) && c.asked.hasSuffix("Make it blue.") }
            await one("the next take starts with the last choices") {
                let a = try fresh(); a.pick(.immersive); a.template = Template.named("world-night"); a.shape = .tall; a.credits = 80; a.wantsLink = false; a.remember()
                let b = try fresh(); b.recall()
                return b.kind == .immersive && b.template?.id == "world-night" && b.shape == .tall && b.credits == 80 && !b.wantsLink && !b.picked && b.depth == .solid
            }
            await one("choices from an older Gibbon do not break it") { UserDefaults.standard.set(["kind": "cinema", "look": "gone", "shape": 9, "template": "x"], forKey: Brand.Key.choices); let c = try fresh(); c.recall(); return c.kind == .quick && c.look == nil && c.template == nil }
            await one("a take nobody talks in still becomes a film, all of it") {
                let c = Cutter(take: Take(session: try session(try await movie(320, 180, seconds: 3)))); try saveWords([], c); c.pick(.quick); c.start()
                guard await until(22, { if case .working = c.stage { false } else { true } }) else { return false }
                if case .done(let film) = c.stage { let got = await length(film); return got > 2.8 && got < 4.5 && c.note.contains("no captions") }; return false
            }
            await one("a headset's 16 kHz voice becomes a film with sound") {
                let c = Cutter(take: Take(session: try session(try await headset()))); try saveWords(said("one two three four five."), c); c.pick(.quick); c.start()
                guard await until(22, { if case .working = c.stage { false } else { true } }) else { return false }
                if case .done(let film) = c.stage { let sounds = await tracks(film, .audio); return sounds == 1 }; return false
            }
            await one("silence covers the whole take, and opens again for each click") {
                let w = QuickCut.silence(30, [.init(time: 2, x: 0, y: 0), .init(time: 12, x: 0, y: 0), .init(time: 29, x: 0, y: 0)])
                return w.count == 2 && w[0].start == 0 && w[0].end == w[1].start && near(w[1].start, 10.8) && near(w[1].end, 29.8)
            }
            await one("forty films open at once all still answer, and give the decoder back", limit: 60) {
                // The Mac runs out of decoders and says nothing. A film then stood at 100% for good.
                let folder = place("forty"); try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
                let copies = try (0..<40).map { n in let to = folder.appendingPathComponent("\(n).mp4"); try FileManager.default.copyItem(at: clip(tall: false), to: to); return to }
                var open: [FrameReader] = []; for url in copies { if let r = await FrameReader.of(url) { open.append(r) } }
                let before = FrameReader.stuck; var got = 0
                await withTaskGroup(of: Bool.self) { all in for r in open { all.addTask { await r.jpeg(at: 0.3) != nil } }; for await one in all where one { got += 1 } }
                print("  \(got) of \(open.count) read fast, \(FrameReader.stuck - before) gave up"); open = []
                guard let again = await FrameReader.of(copies[0]) else { return false }
                return await again.jpeg(at: 0.3) != nil
            }
            await one("frames read in order are the frames that were asked for") {
                // Each made-up frame has its own shade, so a wrong frame shows.
                let url = try await movie(320, 180, seconds: 6)
                guard let reader = await FrameReader.of(url) else { return false }
                func shade(_ image: CGImage?) -> Int {
                    guard let image, let c = CGContext(data: nil, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue) else { return -1 }
                    c.draw(image, in: CGRect(x: 0, y: 0, width: 1, height: 1)); return Int(c.data!.load(as: UInt8.self))
                }
                let exact = AVAssetImageGenerator(asset: AVURLAsset(url: url)); exact.requestedTimeToleranceBefore = .zero; exact.requestedTimeToleranceAfter = .zero
                for t in [0, 1.01, 1.04, 5.5, 0.51, 2.01, 1.98, 5.9] {
                    let want = shade(try await exact.image(at: CMTime(seconds: t, preferredTimescale: 600)).image)
                    let got = shade(await reader.jpeg(at: t).flatMap { NSBitmapImageRep(data: $0)?.cgImage })
                    if abs(got - want) > 3 { print("  at \(t): \(got), not \(want)"); return false }
                }
                return true
            }
            await one("stop goes back to choosing") { let c = try fresh(); try saveWords(said("one two three four five six seven."), c); c.pick(.quick); c.start(); c.cancel(); return c.stage == .choosing && c.picked }
            await one("stop in the middle of a frame never takes Gibbon down") {
                let take = try fresh().take, words = said("This is a small plan. It has two parts.")
                let film = QuickCut.film(words: words, presses: [], camera: false, face: false, look: "daylight", shape: "16:9", seconds: 0)
                for wait in [0, 3, 8, 15, 25, 40] {
                    let stage = FilmStage(take: take); _ = try await stage.open(film: film, words: words, pixels: 640)
                    let frames = (0..<4).map { i in Task { try await stage.picture(at: Double(i) / 30) } }
                    try await Task.sleep(for: .milliseconds(wait)); stage.close()
                    for f in frames { _ = await f.result }
                }
                return true
            }
            await one("pressing Make it five times makes one film") {
                let c = try fresh(); try saveWords(said("This is a small plan. It has two parts."), c); c.pick(.quick); var ends = 0; c.ended = { ends += 1 }
                for _ in 0..<5 { c.start() }
                guard await until(22, { if case .working = c.stage { false } else { true } }) else { return false }
                if case .done(let film) = c.stage { let got = await length(film); return ends == 1 && got > 1 }; return false
            }
            await one("stopping a remake keeps the film that was there") {
                let c = try fresh(); try saveWords(said("This is a small plan. It has two parts."), c); c.pick(.quick)
                let old = c.take.workFolder.appendingPathComponent("quick-\(c.look!)-wide.mp4"); try Data("old".utf8).write(to: old); c.start()
                guard await until(15, { if case .working(let text, _) = c.stage { text.contains("frame") } else { false } }) else { return false }
                try await Task.sleep(for: .milliseconds(150)); c.cancel(); try await Task.sleep(for: .milliseconds(300))
                return (try? Data(contentsOf: old)) == Data("old".utf8)
            }
            await one("a remake takes the old film's place") {
                let c = try fresh(); try saveWords(said("This is a small plan. It has two parts."), c); c.pick(.quick)
                let old = c.take.workFolder.appendingPathComponent("quick-\(c.look!)-wide.mp4"); try Data("old".utf8).write(to: old); c.start()
                let done = await until(22, { if case .done = c.stage { true } else { false } }), size = try Data(contentsOf: old).count
                return done && Home.films(of: c.take.session).count == 1 && size > 5000
            }
            await one("a finished film is found beside its take") { let c = try fresh(); try FileManager.default.createDirectory(at: c.take.workFolder, withIntermediateDirectories: true); let to = c.take.workFolder.appendingPathComponent("quick-pop-wide.mp4"); try FileManager.default.copyItem(at: clip(tall: false), to: to); return Home.films(of: c.take.session).map(\.lastPathComponent) == ["quick-pop-wide.mp4"] }
        }

        // MARK: Drawing on the graphics chip

        /// All 46 looks and 22 ways to set words take a while, so they come in four parts to run side by side: `drawn-1` to `drawn-4`.
        private static var drawn: (looks: [String], captions: [String])?
        private static func drawing(_ n: Int) async {
            func share(_ all: [String]) -> [String] { all.enumerated().filter { $0.offset % 4 == n }.map(\.element) }
            drawn = (share(Look.all.map(\.id)), share(Caption.all.map(\.id))); defer { drawn = nil }
            await chip()
        }
        private static func chip() async {
            let words = said("This is a small plan. It has two parts, and that is all of it.")
            func fresh() throws -> Cutter { Cutter(take: Take(session: try session(clip(tall: false)))) }
            func film(_ look: String = "lab", _ shape: String = "16:9") -> [String: Any] { QuickCut.film(words: words, presses: [], camera: false, face: false, look: look, shape: shape, seconds: 0) }
            func laid(_ film: [String: Any], _ take: Take) async throws -> (FilmStage, FilmLayout) { let s = FilmStage(take: take); return (s, try await s.open(film: film, words: words, pixels: 1920)) }
            guard let probe = try? await laid(film(), fresh().take), Chip.can(probe.1) else { print("chip: built without Rust, so there is nothing to check"); return }
            probe.0.close()
            /// The most the two ways are apart at any of these moments, in steps out of 255.
            func apart(_ plan: [String: Any], at parts: [Double], words strip: Bool = false) async throws -> Int {
                let take = try fresh().take, (stage, layout) = try await laid(plan, take); defer { stage.close(); Chip.off = false }
                var made: [URL] = []; defer { made.forEach { try? FileManager.default.removeItem(at: $0) } }
                for off in [false, true] {
                    Chip.off = off; let to = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + ".mp4"); made.append(to)
                    try await FilmMaker.render(stages: [stage], layout: layout, take: take, to: to) { _ in }
                }
                let long = [await length(made[0]), await length(made[1])]
                guard abs(long[0] - long[1]) < 0.05 else { print("  \(long)"); return 255 }
                var worst = 0
                for part in parts {
                    var small: [[UInt8]] = []
                    for url in made {
                        let eye = AVAssetImageGenerator(asset: AVURLAsset(url: url)); eye.requestedTimeToleranceBefore = .zero; eye.requestedTimeToleranceAfter = .zero
                        let image = try await eye.image(at: CMTime(seconds: long[0] * part, preferredTimescale: 600)).image; var bytes = [UInt8](repeating: 0, count: 320 * 180 * 4)
                        CGContext(data: &bytes, width: 320, height: 180, bitsPerComponent: 8, bytesPerRow: 1280, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)?.draw(image, in: CGRect(x: 0, y: 0, width: 320, height: 180)); small.append(bytes)
                    }
                    // Only where the words are: below the window, left of the face.
                    if strip { small = small.map { picture in (148..<174).flatMap { row in picture[(row * 320 + 60) * 4..<(row * 320 + 246) * 4] } } }
                    worst = max(worst, zip(small[0], small[1]).reduce(0) { $0 + abs(Int($1.0) - Int($1.1)) } / (small[0].count / 4 * 3))
                }
                return worst
            }
            if drawn == nil { await one("the chip and the page draw the same film", limit: 60) { try await apart(film(), at: [0.02, 0.3, 0.6, 0.97]) <= 2 } }
            let six = ["daylight", "fireside", "stage", "pop", "press", "scrap"], part = drawn
            for look in ProcessInfo.processInfo.environment["SAY"] != nil ? [] : Look.all.map(\.id) where part == nil ? six.contains(look) : part!.looks.contains(look) {
                await one("\(look) looks the same drawn both ways", limit: 60) {
                    // The page's snapshots leave the perspective out of a tilted window. The chip doesn't, so those looks only agree roughly.
                    let off = try await apart(film(look), at: [0.02, 0.5, 0.97]), most = ["stage", "daylight", "sessions", "signal", "gold", "render", "mat", "mosaic", "cutaway", "cosmos"].contains(look) ? 12 : 3
                    if off > most { print("  \(look) is \(off) apart") }
                    return off <= most
                }
            }
            for caption in part?.captions ?? ["goldword", "mint"] {
                await one("\(caption) captions look the same drawn both ways", limit: 60) {
                    var said = film("lab"); said["say"] = caption; let off = try await apart(said, at: [0.3, 0.45, 0.6, 0.75], words: true)
                    print("  \(caption) is \(off) apart"); return off <= 2
                }
            }
            if part != nil { return }
            await one("the chip takes every card in every shape", limit: 60) {
                let take = try fresh().take
                // Classic keynote stands on a mirror, which only the page can draw.
                for card in Template.of(.quick) where card.look != "classic" { for shape in FilmShape.allCases { let (stage, layout) = try await laid(film(card.look ?? "", shape.rawValue), take); stage.close(); if !Chip.can(layout) { print("  not \(card.name), \(shape)"); return false } } }
                return true
            }
            await one("a film the chip can't paint goes to the page") {
                let take = try fresh().take; var titled = film(); var scenes = titled["scenes"] as! [[String: Any]]; scenes[0]["text"] = "This is a small plan"; titled["scenes"] = scenes
                let (stage, layout) = try await laid(titled, take); stage.close(); return !Chip.can(layout)
            }
            await one("when the chip gives up, the page still makes the film", limit: 60) {
                let take = try fresh().take; let (stage, layout) = try await laid(film(), take); defer { stage.close() }; var bad = layout
                for plan in ["", "{}", "[1,", "{\"scenes\":[]}"] {
                    bad.plan = plan; let to = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + ".mp4"); defer { try? FileManager.default.removeItem(at: to) }
                    if try await Chip.draw(bad, take: take, fps: 30, frames: 10, to: to, progress: { _ in }) || FileManager.default.fileExists(atPath: to.path) { return false }
                }
                bad.plan = "{}"; let to = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + ".mp4"); defer { try? FileManager.default.removeItem(at: to) }
                try await FilmMaker.render(stages: [stage], layout: bad, take: take, to: to) { _ in }
                return await length(to) > 1
            }
            await one("a film still ends while forty others hold on to the video decoders", limit: 60) {
                // A decoder that never answers at all is checked in Draw/footage.rs. This is as close as the real ones get.
                let take = try fresh().take, (stage, layout) = try await laid(film(), take); defer { stage.close() }
                let to = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + ".mp4"); defer { try? FileManager.default.removeItem(at: to) }
                var held: [AVAssetReader] = []; defer { held.forEach { $0.cancelReading() } }
                for _ in 0..<40 {
                    let asset = AVURLAsset(url: clip(tall: false)); guard let track = try await asset.loadTracks(withMediaType: .video).first else { return false }
                    let reader = try AVAssetReader(asset: asset); reader.add(AVAssetReaderTrackOutput(track: track, outputSettings: [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_420YpCbCr8BiPlanarVideoRange])); reader.startReading(); held.append(reader)
                    // A decoder is only taken with the first picture.
                    nonisolated(unsafe) let out = reader.outputs[0]; Thread.detachNewThread { _ = out.copyNextSampleBuffer() }
                }
                try await Task.sleep(for: .seconds(1))
                let since = Date(), done = try await Chip.draw(layout, take: take, fps: 30, frames: 20, to: to) { _ in }
                print("  \(done ? "drawn anyway" : "handed over to the page") after \(Int(Date().timeIntervalSince(since))) s"); return Date().timeIntervalSince(since) < 20
            }
            await one("stop ends the chip's drawing right away") {
                let take = try fresh().take, (stage, layout) = try await laid(film(), take); defer { stage.close() }
                let to = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + ".mp4"); defer { try? FileManager.default.removeItem(at: to) }
                let job = Task { try await Chip.draw(layout, take: take, fps: 30, frames: 100_000, to: to) { _ in } }
                try await Task.sleep(for: .milliseconds(700)); let since = Date(); job.cancel()
                do { _ = try await job.value; return false } catch { return Date().timeIntervalSince(since) < 2 }
            }
        }

        // MARK: Going through the cuts

        private static func review() async {
            let words = said("This is a small | | plan. It has two parts. Um and that is the whole of it.")
            func plan(_ scenes: [[String: Any]]) -> [String: Any] { Review.named(["scenes": scenes]) }
            func refs(_ film: [String: Any]) -> [String] { (film["scenes"] as? [[String: Any]] ?? []).compactMap { $0["ref"] as? String } }
            func say(_ film: [String: Any], _ i: Int) -> [[Int]] { Review.say((film["scenes"] as! [[String: Any]])[i]) }
            let three = plan([["kind": "screen", "say": [[0, 4]]], ["kind": "screen", "join": true, "say": [[5, 8]]], ["kind": "end", "say": [[10, 16]]]])
            await one("every cut has a name, and keeps it") { refs(three) == ["c1", "c2", "c3"] && refs(Review.named(three)) == ["c1", "c2", "c3"] }
            await one("a name is never used twice, even after its cut is gone") {
                var less = three; less["scenes"] = Array((three["scenes"] as! [[String: Any]]).prefix(2)) + [["kind": "words"]]; return refs(Review.named(less)) == ["c1", "c2", "c4"]
            }
            await one("cutting one out leaves the others alone") {
                var r = Review(); r.toggle(.drop("c2")); let (film, told) = r.applied(to: three, words)
                return refs(film) == ["c1", "c3"] && say(film, 0) == [[0, 4]] && told.count == 1 && told[0].ref == "c3" && told[0].text.contains("It has two parts")
            }
            await one("the last cut standing can not be cut out") { var r = Review(); for c in ["c1", "c2", "c3"] { r.toggle(.drop(c)) }; return refs(r.applied(to: three, words).0).count == 1 }
            await one("a first cut never joins on to nothing") { var r = Review(); r.toggle(.drop("c1")); let f = r.applied(to: three, words).0; return (f["scenes"] as! [[String: Any]])[0]["join"] == nil }
            await one("pressing twice takes it back") { var r = Review(); r.toggle(.drop("c1")); r.toggle(.drop("c1")); return r.moves.isEmpty && r.waiting == 0 }
            await one("holding adds up, stops at five and goes back to nothing") {
                var r = Review(); r.hold("c1", 1); r.hold("c1", 1); let two = r.held("c1"); for _ in 0..<9 { r.hold("c1", 1) }; let most = r.held("c1"); for _ in 0..<9 { r.hold("c1", -1) }
                return two == 2 && most == 5 && r.moves.isEmpty
            }
            await one("a hold lands on the cut") { var r = Review(); r.hold("c1", 2); let (f, told) = r.applied(to: three, words); return ((f["scenes"] as! [[String: Any]])[0]["hold"] as? Double) == 2 && told[0].text == "Held 2 seconds longer" }
            await one("tightening splits at the breath and loses no word") {
                var r = Review(); r.toggle(.tighter("c1")); let f = r.applied(to: three, words).0
                return Review.slack([[0, 4]], words) > 1 && say(f, 0) == [[0, 3], [4, 4]] && Review.slack([[5, 8]], words) == 0
            }
            await one("tighter and longer live together") { var r = Review(); r.hold("c1", 1); r.toggle(.tighter("c1")); let f = r.applied(to: three, words).0; return say(f, 0).count == 2 && (f["scenes"] as! [[String: Any]])[0]["hold"] != nil }
            func cut(_ ref: String, _ say: [[Int]]) -> Review.Cut { .init(ref: ref, kind: "screen", at: 0, length: 1, say: say, heard: [], text: "") }
            await one("what was left out is listed where it was said") { let g = Review.gone([cut("c1", [[0, 4]]), cut("c2", [[5, 8]]), cut("c3", [[10, 14]])], words); return g.map(\.text) == ["Um", "of it."] && g.map(\.after) == ["c2", "c3"] }
            await one("a film with no words has nothing left out") { Review.gone([cut("c1", [])], words).isEmpty }
            await one("brought back words go back in their place") { var r = Review(); r.toggle(.back(9, 9)); let f = r.applied(to: three, words).0; return say(f, 1) == [[5, 8], [9, 9]] }
            await one("words from before the first cut can come back too") {
                let late = plan([["kind": "screen", "say": [[3, 8]]]]); var r = Review(); r.toggle(.back(0, 2)); return say(r.applied(to: late, words).0, 0) == [[0, 2], [3, 8]]
            }
            await one("an agent can not slip code into a cut") { let s = Review.merged(["kind": "words", "ref": "c1"], ["code": "x", "module": "y", "ref": "c9", "text": "Hi", "title": NSNull()]); return s["code"] == nil && s["module"] == nil && s["ref"] as? String == "c1" && s["text"] as? String == "Hi" && s["title"] == nil }
            await one("a drawing lands on the frame, the right way up") {
                let c = CGContext(data: nil, width: 100, height: 100, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
                let made = NSBitmapImageRep(cgImage: Marks.drawn([[CGPoint(x: 0.1, y: 0.1), CGPoint(x: 0.9, y: 0.1)]], on: c.makeImage()!))
                return (made.colorAt(x: 50, y: 10)?.redComponent ?? 0) > 0.8 && (made.colorAt(x: 50, y: 90)?.redComponent ?? 1) < 0.1
            }
            await one("a place on the line is a moment in the film") { ScrubLine.moment(50, width: 200, length: 40) == 10 && ScrubLine.moment(-9, width: 200, length: 40) == 0 && ScrubLine.moment(900, width: 200, length: 40) == 40 && ScrubLine.moment(5, width: 0, length: 40) == 0 }
            await one("a click on a dot opens that comment, and beside it does not") {
                let a = UUID(), b = UUID(), dots = [(a, 10.0), (b, 12.0)]
                return ScrubLine.dot(dots, near: 52, width: 200, length: 40) == a && ScrubLine.dot(dots, near: 58, width: 200, length: 40) == b && ScrubLine.dot(dots, near: 100, width: 200, length: 40) == nil
            }
            await one("a fast hand ends on the last place, on the right frame") {
                let s = Screening(); s.load(try await movie(320, 180, seconds: 3), face: nil, lead: 0, playing: false); guard await until(5, { s.length > 2 && s.player.currentItem?.status == .readyToPlay }) else { return false }
                for i in 0..<60 { s.skim(to: Double(i) / 25); try await Task.sleep(for: .milliseconds(4)) }
                s.skim(to: 1.2); let there = await until(5, { near(s.player.currentTime().seconds, 1.2, 0.05) }); let time = s.time; s.close(); return there && near(time, 1.2, 0.05)
            }
            func made() async throws -> (Cutter, URL)? {
                let s = try session(clip(tall: false)), c = Cutter(take: Take(session: s))
                try saveWords(said("This is a small plan. It has two parts. Here is the one. And here is the other."), c); c.pick(.quick); c.start()
                guard await until(22, { if case .working = c.stage { false } else { true } }), case .done(let film) = c.stage else { throw CutError("the film stopped at: \(c.stage)") }
                return (c, film)
            }
            func again(_ c: Cutter, _ film: URL) async -> Cutter { let n = Cutter(take: c.take); n.engine = .claudeApp; n.errand = .revise(film); n.start(); _ = await until(22, { if case .working = n.stage { false } else { true } }); return n }
            await one("a finished film comes with its cuts") { guard let (_, film) = try await made(), let r = Review.load(film), let v = r.latest else { return false }; let l = await length(film); return v.n == 1 && !v.cuts.isEmpty && near(v.length, l) && v.cuts[0].heard.count > 3 }
            await one("holding a cut makes version 2, longer, and keeps version 1") {
                guard let (c, film) = try await made(), var r = Review.load(film) else { return false }
                r.hold("c1", 1); try r.save(film); let was = r.latest!.length, n = await again(c, film); guard n.stage == .done(film), let now = Review.load(film) else { return false }
                let one = await length(Review.movie(1, of: film)), two = await length(film)
                return now.versions.map(\.n) == [1, 2] && now.moves.isEmpty && near(one, was) && near(two, was + 1) && now.latest?.changes.map(\.text) == ["Held 1 second longer"] && Home.films(of: c.take.session).count == 1
            }
            await one("stopping half way keeps the film and every note") {
                guard let (c, film) = try await made(), var r = Review.load(film) else { return false }
                r.hold("c1", 1); try r.save(film); let was = try Data(contentsOf: film); let n = Cutter(take: c.take); n.errand = .revise(film); n.start(); try await Task.sleep(for: .milliseconds(250)); n.cancel(); try await Task.sleep(for: .milliseconds(600))
                let left = try Data(contentsOf: film); return n.stage == .choosing && left == was && Review.load(film) == r
            }
            await one("a note gets an answer, and only what it asked for changes") {
                guard let (c, film) = try await made(), var r = Review.load(film), let v = r.latest else { return false }
                let desk = place("answers"); try FileManager.default.createDirectory(at: desk, withIntermediateDirectories: true); Harness.answers = desk; defer { Harness.answers = nil }
                let note = Review.Note(version: 1, ref: v.cuts[0].ref, at: 0.5, text: "Hold this longer", marks: [[CGPoint(x: 0.2, y: 0.2), CGPoint(x: 0.6, y: 0.6)]])
                r.notes = [note]; try r.save(film)
                let cuts = v.cuts.indices.map { "{\"was\":\($0),\"set\":\($0 == 0 ? "{\"hold\":1}" : "{}")}" }.joined(separator: ",")
                try Data("{\"cuts\":[\(cuts)],\"replies\":[{\"note\":1,\"did\":\"Holds one second longer\",\"cut\":0}],\"questions\":[{\"cut\":0,\"ask\":\"How long?\",\"lean\":\"One is enough.\",\"used\":0,\"options\":[{\"name\":\"One\",\"set\":{\"hold\":1}},{\"name\":\"Three\",\"set\":{\"hold\":3}}]}]}".utf8).write(to: desk.appendingPathComponent("revise.json"))
                let n = await again(c, film); guard n.stage == .done(film), let now = Review.load(film), let q = now.questions.first else { print("  ", n.stage); return false }
                let asked = try String(contentsOf: desk.appendingPathComponent("revise.txt"), encoding: .utf8)
                return now.notes[0].answered == 2 && now.notes[0].replies.map(\.text) == ["Holds one second longer"] && now.latest?.changes.count == 1 && asked.contains("Hold this longer") && asked.contains("note-1.jpg") && FileManager.default.fileExists(atPath: c.take.workFolder.appendingPathComponent("note-1.jpg").path)
                    && now.open.isEmpty && q.version == 2 && FileManager.default.fileExists(atPath: Review.still(q, 1, of: film).path)
            }
            await one("an empty answer leaves the film alone") {
                guard let (c, film) = try await made(), var r = Review.load(film) else { return false }
                let desk = place("answers"); try FileManager.default.createDirectory(at: desk, withIntermediateDirectories: true); Harness.answers = desk; defer { Harness.answers = nil }
                r.notes = [.init(version: 1, ref: "c1", at: 0.2, text: "Hm")]; try r.save(film); try Data("{\"cuts\":[],\"replies\":[]}".utf8).write(to: desk.appendingPathComponent("revise.json"))
                let n = await again(c, film); if case .failed = n.stage { return Review.load(film) == r }; return false
            }
            await one("making the film again starts over, and says so") {
                guard let (c, film) = try await made(), var r = Review.load(film) else { return false }
                r.notes = [.init(version: 1, ref: "c1", at: 0.2, text: "Hm")]; r.hold("c1", 1); try r.save(film); c.start(); guard await until(22, { if case .working = c.stage { false } else { true } }), let now = Review.load(film) else { return false }
                return now.versions.count == 2 && now.waiting == 0 && now.latest?.changes.map(\.text) == ["Started over"] && Set(now.versions[0].cuts.map(\.ref)).isDisjoint(with: now.versions[1].cuts.map(\.ref))
            }
            await one("approving hands over the whole folder", limit: 70) {        // draws the whole film again in 4K
                guard let (c, film) = try await made(), Review.load(film) != nil else { return false }
                let to = place("out"), n = Cutter(take: c.take); n.errand = .deliver(film, version: 1, to: to, title: "My plan"); n.start()
                guard await until(65, { if case .working = n.stage { false } else { true } }), n.stage == .done(film), let folder = n.delivered else { return false }
                let files = Set(try FileManager.default.contentsOfDirectory(atPath: folder.path)), track = try await AVURLAsset(url: folder.appendingPathComponent("My plan, 4K.mp4")).loadTracks(withMediaType: .video)[0]
                let size = try await track.load(.naturalSize), srt = try String(contentsOf: folder.appendingPathComponent("My plan.srt"), encoding: .utf8)
                return files.isSuperset(of: ["My plan, 4K.mp4", "My plan.mp4", "My plan.srt", "My plan, picture 1.png"]) && size.width == 3840 && srt.contains("This is a small plan.") && srt.hasPrefix("1\n00:00:00,") && Review.load(film)?.approved == 1
            }
            await one("a film from before versions gets its cuts back") {
                guard let (c, film) = try await made() else { return false }
                try FileManager.default.removeItem(at: Review.folder(of: film)); let yes = await Cutter(take: c.take).adopt(film); let twice = await Cutter(take: c.take).adopt(film)
                return yes && !twice && Review.load(film)?.versions.count == 1
            }
            await one("another film's plan is never taken for this one's") {
                guard let (c, film) = try await made() else { return false }
                try FileManager.default.removeItem(at: Review.folder(of: film)); let other = film.deletingLastPathComponent().appendingPathComponent("quick-pop-tall.mp4"); try FileManager.default.copyItem(at: film, to: other)
                return await !Cutter(take: c.take).adopt(other)
            }
        }
        private static func saveWords(_ words: [RecordingTranscriptWord], _ c: Cutter) throws {
            try FileManager.default.createDirectory(at: c.take.workFolder, withIntermediateDirectories: true)
            try JSONEncoder().encode(words).write(to: c.take.workFolder.appendingPathComponent("words.json"))
        }

        // MARK: The recorder card, for real

        private static func card() async {
            let bar = RecordingBarPresenter.shared, set = UserDefaults.standard
            set.set("", forKey: GibbonPreferences.recordingCameraDeviceIDKey); set.set("", forKey: GibbonPreferences.recordingMicrophoneDeviceIDKey)
            set.set("screen", forKey: "recorderSource")
            func panel() -> NSPanel? { NSApp.windows.compactMap { $0 as? NSPanel }.first { $0.isVisible && $0.frame.height > RecorderCard.tallest } }
            /// GIBBON_SHOTS is a folder to draw the real panel into.
            func draw(_ name: String) {
                guard let to = ProcessInfo.processInfo.environment["GIBBON_SHOTS"], let view = panel()?.contentView, let map = view.bitmapImageRepForCachingDisplay(in: view.bounds) else { return }
                view.cacheDisplay(in: view.bounds, to: map); try? map.representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: to).appendingPathComponent("panel-\(name).png"))
            }
            await one("the card opens, whole, on the screen") {
                bar.showPicker(); try await Task.sleep(for: .milliseconds(500)); draw("ready")
                guard let frame = bar.barFrame, let room = NSScreen.screens.first(where: { $0.frame.intersects(frame) })?.visibleFrame else { return false }
                return bar.shown && bar.mode == .picker && frame.width == RecorderCard.width && frame.height > 400 && room.insetBy(dx: -1, dy: -1).contains(frame)
            }
            await one("with no camera chosen, no camera wakes up") { !CameraRecordingManager.shared.isRunning && CameraRecordingManager.shared.mirror == nil }
            await one("the script opens on top and still fits") {
                bar.toggleTeleprompter(); try await Task.sleep(for: .milliseconds(700)); draw("script")
                guard let frame = bar.barFrame, let room = NSScreen.screens.first(where: { $0.frame.intersects(frame) })?.visibleFrame else { return false }
                bar.toggleTeleprompter(); try await Task.sleep(for: .milliseconds(500)); return room.insetBy(dx: -1, dy: -1).contains(frame)
            }
            await one("close puts it away") { bar.close(); return !bar.shown && panel() == nil }
            await one("the shortcut closes it all the way") { bar.togglePicker(); let up = bar.shown; bar.togglePicker(); return up && !bar.shown && !CameraRecordingManager.shared.isRunning }
            await one("open and close thirty times ends closed") { for _ in 0..<30 { bar.showPicker(); bar.close() }; return !bar.shown && panel() == nil }
            await one("just me shows the card before the camera is awake, for people who said no to the notch") { set.set(false, forKey: Notch.key); defer { set.removeObject(forKey: Notch.key) }; bar.showCamera(); try await Task.sleep(for: .milliseconds(300)); let up = bar.shown && bar.mode == .recording && panel() != nil; bar.hide(); return up && !bar.shown }
        }

        // MARK: Who draws

        private static func agents() async {
            let desk = Desk.shared, set = UserDefaults.standard, odd = "/Apps/Sai's \"Gibbon\"/Gibbon"
            func forget() { for key in [Brand.Key.guest, Brand.Key.guests] + Engine.allCases.map({ Brand.Key.met + $0.rawValue }) { set.removeObject(forKey: key) } }
            await one("every logo is there, and Claude's keeps its colour") {
                guard [Logo.claude, .openai, .cursor, .meta].allSatisfy({ $0.image != nil }), Logo.openai.image!.isTemplate, !Logo.claude.image!.isTemplate else { return false }
                let map = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: 32, pixelsHigh: 32, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
                NSGraphicsContext.saveGraphicsState(); NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: map); Logo.claude.image!.draw(in: NSRect(x: 0, y: 0, width: 32, height: 32)); NSGraphicsContext.restoreGraphicsState()
                guard let dot = map.colorAt(x: 16, y: 16) else { return false }; return dot.redComponent > 0.75 && dot.blueComponent < 0.5 && dot.alphaComponent > 0.9
            }
            await one("everybody is known by the name they give") {
                let said: [(String, Engine)] = [("claude-ai", .claudeApp), ("Claude Desktop", .claudeApp), ("claude-code", .claudeApp), ("", .claudeApp), ("codex-mcp-client", .chatgptApp), ("ChatGPT", .chatgptApp), ("cursor-vscode", .agent), ("Visual Studio Code", .agent), ("muse-code", .agent), ("my-robot", .agent)]
                for (name, engine) in said where Engine.app(name) != engine { throw CutError(name) }
                return true
            }
            await one("a new agent says hello, and is called by its name") {
                forget(); defer { forget() }; let before = desk.hellos; desk.meet("muse-code")
                guard desk.current == .agent, Engine.agent.name == "Muse Code", desk.guest == .muse, desk.hasMet(Guest.muse), !desk.hasMet(Guest.cursor), desk.hellos == before + 1, await Engine.agent.isSignedIn() else { return false }
                desk.meet("cursor-vscode"); return Engine.agent.name == "Cursor" && desk.hasMet(Guest.muse) && desk.hasMet(Guest.cursor) && !desk.hasMet(Guest.vscode)
            }
            await one("a rude name is cut short, on one line") {
                let name = Desk.name("evil\nname\u{0007}" + String(repeating: "x", count: 400)); return name.count <= 24 && !name.contains("\n") && !name.contains("\u{0007}") && Desk.name("\n ") == "Another agent" && Desk.name("my-robot") == "My robot"
            }
            await one("Cursor's link says exactly what to run") {
                guard let link = Guest.cursor.link(odd), link.scheme == "cursor", let q = URLComponents(url: link, resolvingAgainstBaseURL: false)?.queryItems, let code = q.first(where: { $0.name == "config" })?.value, let data = Data(base64Encoded: code) else { return false }
                let said = try JSONSerialization.jsonObject(with: data) as? [String: Any]; return said?["command"] as? String == odd && said?["args"] as? [String] == ["--mcp"]
            }
            await one("so does VS Code's") {
                guard let link = Guest.vscode.link(odd)?.absoluteString, link.hasPrefix("vscode:mcp/install?"), let text = link.dropFirst("vscode:mcp/install?".count).removingPercentEncoding else { return false }
                let said = try JSONSerialization.jsonObject(with: Data(text.utf8)) as? [String: Any]; return said?["name"] as? String == "gibbon" && said?["command"] as? String == odd
            }
            await one("the settings to copy are real JSON, and a quote in the path can't break out of the command") {
                let all = try JSONSerialization.jsonObject(with: Data(MCP.settings(odd).utf8)) as? [String: [String: [String: Any]]]
                let out = try await Shell.run(URL(fileURLWithPath: "/bin/sh"), ["-c", "printf %s " + MCP.quoted(odd)], in: FileManager.default.temporaryDirectory, timeout: 5)
                return all?["mcpServers"]?["gibbon"]?["command"] as? String == odd && String(decoding: out.output, as: UTF8.self) == odd
            }
            await one("everyone else gets words to paste, with the program in them") { Guest.allCases.allSatisfy { $0.words(MCP.program).contains(MCP.program) } }
        }

        // MARK: May it see the screen

        private static func pass() async {
            let bar = RecordingBarPresenter.shared, p = ScreenPass.shared, set = UserDefaults.standard
            let real = (p.here, p.fresh, p.works, p.request, p.openSettings)
            var here = false, fresh = false, works = false, requests = 0, lists = 0
            p.forget(); defer { p.forget() }
            p.here = { here }; p.fresh = { fresh }; p.works = { works }; p.request = { requests += 1 }; p.openSettings = { lists += 1 }
            set.set("", forKey: GibbonPreferences.recordingCameraDeviceIDKey); set.set("", forKey: GibbonPreferences.recordingMicrophoneDeviceIDKey); set.set("window", forKey: "recorderSource")
            await one("opening the card doesn't ask macOS anything") { bar.showPicker(); try await Task.sleep(for: .milliseconds(200)); return requests == 0 && p.step == .ask }
            await one("a window without permission shows the ask, not a dead sheet") { bar.point(.window); return !RecordingSourceTargetPresenter.shared.isActive && bar.shown && p.step == .turnOn && requests == 1 && lists == 0 }
            await one("an area without permission does the same, and opens the list this time") { bar.point(.area); return !RecordingAreaSelectionPresenter.shared.isActive && bar.shown && requests == 2 && lists == 1 }
            await one("the shortcut never counts down first") { OneKey.countedScreen(); try await Task.sleep(for: .milliseconds(100)); return !CaptureCountdownPresenter.shared.isRunning && !ScreenRecordingManager.shared.isActive }
            await one("allowed, but this copy can't use it yet: reopen") { fresh = true; return await until(4) { p.step == .reopen } }
            await one("it comes back to the card once") { p.comeBack() && !p.comeBack() }
            await one("an old ask doesn't pop up the card") { set.set(Date().addingTimeInterval(-1000), forKey: "screenPassComeBack"); return !p.comeBack() }
            await one("allowed and working: it just carries on") { works = true; bar.close(); p.lost(); return await until(4) { p.allowed } }
            await one("a yes that turns out to be a no isn't believed twice") { here = true; fresh = false; p.lost(); try await Task.sleep(for: .milliseconds(1200)); return !p.allowed }
            await one("closing the card stops the watching") { bar.close(); fresh = true; try await Task.sleep(for: .milliseconds(1300)); return !p.allowed }
            (p.here, p.fresh, p.works, p.request, p.openSettings) = real
            await one("Docker and a page about clocks can be picked, the Dock can't") {
                let part = RecordingSourceCatalog.isPartOfTheMac
                return !part("com.docker.docker", "Docker Desktop") && !part("com.google.Chrome", "Battery life, tested") && !part("com.apple.Safari", "Clock") && !part("com.apple.Notes", "clock repair") && part("com.apple.dock", "Dock") && part("com.apple.finder", "")
            }
            await one("sides are always even") { [(1281.0, 1280), (800, 800), (1, 2), (2.6, 2)].allSatisfy { ScreenRecordingManager.even($0.0) == $0.1 } }
        }

        // MARK: Folders and links

        private static func home() async {
            let h = Home.shared
            for f in h.folders { h.removeFolder(f.id) }
            await one("new folders get different names") { h.addFolder(); h.addFolder(); return Set(h.folders.map(\.name)).count == 2 }
            await one("a recording lies in one folder at a time") { let a = h.folders[0].id, b = h.folders[1].id; h.put("x", in: a); h.put("x", in: b); return h.folder(a)?.items == [] && h.folder(b)?.items == ["x"] }
            await one("out of every folder") { h.put("x", in: nil); return h.folder(holding: "x") == nil }
            await one("an empty name is refused") { let id = h.folders[0].id, was = h.folders[0].name; h.rename(id, to: "   "); return h.folder(id)?.name == was }
            await one("a renamed folder keeps its name") { let id = h.folders[0].id; h.rename(id, to: " Demos "); return h.folder(id)?.name == "Demos" }
            await one("removing the open folder goes back to Everything") { let id = h.folders[0].id; h.place = .folder(id); h.removeFolder(id); return h.place == .everything && h.folder(id) == nil }
            await one("folders are on disk") { FileManager.default.fileExists(atPath: Brand.folder.appendingPathComponent("folders.json").path) }
            await one("a finished take opens on the three choices") { let s = try session(clip(tall: false)); TinyWindow.shared.show(s, quietly: true); return h.making && h.place == .item(Home.id(s)) && TinyWindow.shared.cutter?.picked == false && h.film == nil }
            func words(_ s: RecordingSession) throws { try saveWords(said("This is a small plan. It has two parts."), Cutter(take: Take(session: s))) }
            let sent = (h.send, h.canLink)
            await one("take, choice, film, link: the whole way") {
                let s = try session(clip(tall: false)); try words(s); h.canLink = { true }; h.send = { _, _ in "https://example.test/whole" }
                TinyWindow.shared.show(s, quietly: true); let c = TinyWindow.shared.cutter!
                c.wantsLink = true; c.pick(.quick); c.start()
                guard await until(20, { h.film != nil }), let film = h.film else { return false }
                let shown = !h.making && h.place == .item(Home.id(s)); return await until(5, { h.link(for: film) == "https://example.test/whole" }) && shown
            }
            await one("no link when the person said no") {
                let s = try session(clip(tall: false)); try words(s); var asked = 0; h.send = { _, _ in asked += 1; return "x" }
                TinyWindow.shared.show(s, quietly: true); let c = TinyWindow.shared.cutter!
                c.wantsLink = false; c.pick(.quick); c.start()
                guard await until(20, { h.film != nil }) else { return false }
                try await Task.sleep(for: .milliseconds(100)); return asked == 0
            }
            await one("a new take while a film is being made still opens") {
                let a = try session(clip(tall: false)), b = try session(clip(tall: false)); try words(a)
                TinyWindow.shared.show(a, quietly: true); let c = TinyWindow.shared.cutter!; c.pick(.quick); c.start()
                TinyWindow.shared.show(b, quietly: true); let there = h.place == .item(Home.id(b)) && !h.making && TinyWindow.shared.cutter === c
                c.cancel(); TinyWindow.shared.show(b, quietly: true); return there && h.making && TinyWindow.shared.cutter !== c
            }
            (h.send, h.canLink) = sent
            await one("a click opens a recording and keeps its row lit, the next one closes it, whoever reports the click first") {
                let s = try session(clip(tall: false)), id = Home.id(s), work = Take(session: s).workFolder
                try FileManager.default.createDirectory(at: work, withIntermediateDirectories: true)
                try FileManager.default.copyItem(at: clip(tall: false), to: work.appendingPathComponent("quick-stage-wide.mp4"))
                h.open(s, quietly: true); guard h.films[id]?.count == 1, await until(5, { h.item(id) != nil }) else { return false }
                for listFirst in [true, false] {
                    let t = Twist(); t.byMouse = { true }; h.place = .everything
                    @MainActor func click(_ row: Twist.Spot) async { let here = t.spot(h) == row; if listFirst, !here { t.go(row, h) }; t.tapped(row, h); if !listFirst, !here { t.go(row, h) }; await t.trip?.value; t.arrived(h) }
                    await click(.item(id)); guard h.place == .item(id), h.film != nil, t.isOpen(.item(id)), t.spot(h) == .item(id) else { throw CutError("the first click, \(listFirst)") }
                    await click(.item(id)); guard h.place == .item(id), !t.isOpen(.item(id)), t.spot(h) == .item(id) else { throw CutError("the second click, \(listFirst)") }
                    await click(.item(id)); guard t.isOpen(.item(id)) else { throw CutError("the third click, \(listFirst)") }
                    await click(.film(id, nil)); guard h.film == nil, t.spot(h) == .film(id, nil) else { throw CutError("the recording under it, \(listFirst)") }
                    await click(.everything); guard h.place == .everything, t.isOpen(.item(id)) else { throw CutError("leaving moved the rows, \(listFirst)") }
                }
                return true
            }
            await one("arrow keys pass by without opening every page") {
                let t = Twist(); t.byMouse = { false }; h.place = .everything; let a = h.addFolder().id, b = h.addFolder().id
                t.go(.folder(a), h); let lit = t.spot(h) == .folder(a) && h.place == .everything
                t.go(.folder(b), h); await t.trip?.value
                // The first click after the keys closes it. It isn't mistaken for the one that got here.
                t.tapped(.folder(b), h); let shut = !t.isOpen(.folder(b)); h.removeFolder(a); h.removeFolder(b); return lit && shut
            }
            await one("the light behind a page is blurred once, small, and has no hard edges") {
                let space = CGColorSpaceCreateDeviceRGB(), c = CGContext(data: nil, width: 640, height: 360, bitsPerComponent: 8, bytesPerRow: 0, space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
                c.setFillColor(.white); c.fill(CGRect(x: 0, y: 0, width: 640, height: 360)); c.setFillColor(.black); c.fill(CGRect(x: 0, y: 0, width: 320, height: 360))
                guard let soft = Backdrop.soften(c.makeImage()!), soft.width == 160, soft.height == 90 else { return false }
                let bitmap = NSBitmapImageRep(cgImage: soft), row = (0..<160).map { bitmap.colorAt(x: $0, y: 45)!.redComponent }
                return zip(row, row.dropFirst()).allSatisfy { abs($0 - $1) < 0.09 } && row[0] < 0.2 && row[159] > 0.8
            }
            await one("going somewhere else closes the choices") { h.place = .everything; return !h.making && h.film == nil }
        }
        private static func links() async {
            let h = Home.shared, was = h.send
            var sent: [URL] = []
            h.send = { file, _ in sent.append(file); try await Task.sleep(for: .milliseconds(40)); return "https://example.test/\(sent.count)" }
            func file() throws -> URL { let to = place("mp4"); try FileManager.default.copyItem(at: clip(tall: false), to: to); return to }
            await one("a film goes up once and the link is kept") { let f = try file(), n = sent.count; let a = try await h.makeLink(for: f, title: "One"), b = try await h.makeLink(for: f, title: "One"); return a == b && sent.count == n + 1 }
            await one("asking twice at once sends it once") { let f = try file(), n = sent.count; async let a: Bool = fails { _ = try await h.makeLink(for: f, title: "T") }; async let b: Bool = fails { _ = try await h.makeLink(for: f, title: "T") }; let r = await [a, b]; return sent.count == n + 1 && r.filter { $0 }.count == 1 }
            await one("a changed film needs a new link") { let f = try file(); _ = try await h.makeLink(for: f, title: "T"); try FileManager.default.setAttributes([.modificationDate: Date(timeIntervalSince1970: 1e9)], ofItemAtPath: f.path); return h.link(for: f) == nil }
            await one("people see the recording's name, not a code") { _ = try await h.makeLink(for: try file(), title: "Week 51: plan/final"); return sent.last?.lastPathComponent == "Week 51. plan.final.mp4" }
            await one("a failed upload can be tried again") { let f = try file(), ok = h.send; h.send = { _, _ in throw CutError("offline") }; let failed = await fails { _ = try await h.makeLink(for: f, title: "T") }; h.send = ok; let quiet = !h.linking.contains(f); return try await h.makeLink(for: f, title: "T").hasPrefix("https") && failed && quiet }
            await one("a name of dots and a very long name are safe") { Home.fileName(URL(fileURLWithPath: "/a.mp4"), "...") == "Gibbon.mp4" && Home.fileName(URL(fileURLWithPath: "/a.mp4"), String(repeating: "a", count: 900)).count < 130 }
            await one("without storage set up, nothing is sent") { !CloudUploader.shared.isConfigured }
            h.send = was
        }

        // MARK: What people read

        private static func words() async {
            func item(_ name: String, _ hour: Int, _ length: Double?) -> CaptureLibraryItem {
                let when = Calendar.current.date(from: DateComponents(year: 2026, month: 12, day: 23, hour: hour, minute: 5))!
                return CaptureLibraryItem(id: name, historyIDs: [], name: name, fileURL: clip(tall: false), session: nil, createdAt: when, modifiedAt: when, pixelWidth: 1, pixelHeight: 1, duration: length, isVideo: true, hasEdits: false, hasDraft: false, cloudURL: nil, source: nil, thumbnailKey: name)
            }
            await one("a code name becomes a time of day") { item("Gibbon_2026-12-23-03", 9, 1).title.contains("morning") && item("Gibbon_2026", 2, 1).title.contains("late night") && item("Gibbon_2026", 19, 1).title.contains("evening") }
            await one("a real name is left alone") { item("Launch demo", 9, 1).title == "Launch demo" }
            await one("lengths read well") { item("a", 1, 8.7).length == "9 sec" && item("a", 1, 60).length == "1 min" && item("a", 1, 95).length == "1 min 35" && item("a", 1, nil).length == "" && item("a", 1, .nan).length == "" }
            await one("film names read well") { filmName(URL(fileURLWithPath: "/agentic-pop-tall.mp4")) == "Pop, tall" && filmName(URL(fileURLWithPath: "/quick-stage-wide-4k.mp4")) == "Stage, 4K" }
            await one("every edit has a name, a line and an icon") { EditKind.allCases.allSatisfy { !$0.name.isEmpty && !$0.line.isEmpty && NSImage(systemSymbolName: $0.icon, accessibilityDescription: nil) != nil } }
        }

        // MARK: Added styles

        private static func skills() async {
            func write(_ name: String, _ text: String) throws -> URL { let f = work.appendingPathComponent("s\(count)"); count += 1; try FileManager.default.createDirectory(at: f, withIntermediateDirectories: true); let u = f.appendingPathComponent(name); try Data(text.utf8).write(to: u); return u }
            await one("a skill file takes the name inside it") { try await SkillStore.add(try write("SKILL.md", "---\nname: Bold cuts\n---\nCut fast.")).name == "Bold cuts" }
            await one("adding it again replaces it") { _ = try await SkillStore.add(try write("SKILL.md", "---\nname: Bold cuts\n---\nCut slow.")); return SkillStore.all().filter { $0.name == "Bold cuts" }.count == 1 && SkillStore.all().first { $0.name == "Bold cuts" }!.guide.contains("slow") }
            await one("a folder brings its pictures, not its scripts") {
                let u = try write("SKILL.md", "Hello there"); let d = u.deletingLastPathComponent(); try Data("rm".utf8).write(to: d.appendingPathComponent("run.sh")); try Data("x".utf8).write(to: d.appendingPathComponent("a.png"))
                let s = try await SkillStore.add(d); let names = try FileManager.default.contentsOfDirectory(atPath: s.folder.path); return names.contains("a.png") && !names.contains("run.sh")
            }
            await one("a zip works") { let u = try write("SKILL.md", "---\nname: Zipped\n---\nHi"), zip = work.appendingPathComponent("z\(count).zip"); _ = try await Shell.run(URL(fileURLWithPath: "/usr/bin/ditto"), ["-c", "-k", u.deletingLastPathComponent().path, zip.path], in: work, timeout: 20); return try await SkillStore.add(zip).name == "Zipped" }
            await one("a broken zip is refused") { let u = try write("bad.zip", "not a zip"); return await fails { _ = try await SkillStore.add(u) } }
            await one("a program is refused") { let u = try write("virus.exe", "MZ"); return await fails { _ = try await SkillStore.add(u) } }
            await one("an empty folder is refused") { let d = work.appendingPathComponent("empty\(count)"); try FileManager.default.createDirectory(at: d, withIntermediateDirectories: true); return await fails { _ = try await SkillStore.add(d) } }
            await one("a one second video is too short to copy") { await fails { _ = try await SkillStore.add(clip(tall: false)) } }
            await one("a reference video becomes a style with pictures") { let v = try await movie(320, 180, seconds: 3); let s = try await SkillStore.add(v); return s.isVideo && s.stills.count >= 6 && s.guide.contains("Median shot") }
            await one("a name with slashes stays in its folder") { let s = try await SkillStore.add(try write("SKILL.md", "---\nname: ../../a/b\n---\nHi")); return s.folder.deletingLastPathComponent().standardizedFileURL == SkillStore.shelf.standardizedFileURL }
            for s in SkillStore.all() { try? FileManager.default.removeItem(at: s.folder) }
        }

        // MARK: What is in the box

        private static func ship() async {
            await one("the waiting gibbon draws on this Mac") { await GibbonWait.complaint().map { print($0); return false } ?? true }
            await one("every step of a film has its own thing to do") {
                let says: [(String, WaitAct)] = [("Getting ready", .listen), ("Listening to what you said", .listen), ("Watching the recording", .think), ("Claude is choosing the story", .think), ("Claude is reading your notes", .think), ("Claude is drawing 6 new scenes", .draw), ("Sloosh is making 3 pictures and clips", .draw), ("Fixing the story", .cut), ("Putting it together", .cut), ("Drawing every frame", .print)]
                return says.allSatisfy { WaitAct.of($0.0) == $0.1 } && WaitAct.of("Drawing every frame", chat: true) == .think
            }
            // The first time ever, the Mac builds the shaders, and a busy Mac takes its time. The Metal gibbon is on screen until then.
            await one("the cutting desk opens, moves and closes", limit: 130) {
                let page = WaitPage(), web = page.open(), window = NSWindow(contentRect: CGRect(x: -9000, y: -9000, width: 640, height: 480), styleMask: .borderless, backing: .buffered, defer: false)
                window.isReleasedWhenClosed = false; window.contentView = web; window.orderBack(nil); defer { page.close(); window.close() }
                guard await until(120, { page.ready }) else { let at = try await web.callAsyncJavaScript("return document.readyState + ' ' + performance.now() + ' ' + JSON.stringify(window.marks ?? 0)", arguments: [:], in: nil, contentWorld: .page); throw CutError("the page got to: \(at ?? "nothing")") }
                for act in WaitAct.allCases { page.show(act: act, value: 0.5, drafts: [], spot: CGRect(x: 0, y: 0, width: 640, height: 300), night: true, still: false); try await Task.sleep(for: .milliseconds(120)) }
                // Drawn by hand, because a window nobody can see gets no turns from WebKit.
                let lit = try await web.callAsyncJavaScript("""
                    const c = document.querySelector('canvas'), look = async t => { WAIT.draw(t, .1, 3); const s = Object.assign(document.createElement('canvas'), { width: 40, height: 30 }).getContext('2d'); s.drawImage(c, 0, 0, 40, 30); return [...s.getImageData(0, 0, 40, 30).data]; };
                    const a = await look(1), b = await look(2.3); return JSON.stringify([Math.max(...a.filter((_, i) => i % 4 < 3)), a.reduce((n, v, i) => n + (Math.abs(v - b[i]) > 6), 0), WAIT.now.act === 'print' ? 1 : 0]);
                    """, arguments: [:], in: nil, contentWorld: .page) as? String
                let n = try JSONDecoder().decode([Double].self, from: Data((lit ?? "[]").utf8)); guard n.count == 3, n[0] > 120, n[1] > 20, n[2] == 1 else { throw CutError("it drew \(n)") }; return true
            }
            await one("the waiting gibbon moves softly, the wall never flickers, and time running backwards breaks nothing", limit: 130) {
                let page = WaitPage(), web = page.open(), window = NSWindow(contentRect: CGRect(x: -9000, y: -9000, width: 640, height: 480), styleMask: .borderless, backing: .buffered, defer: false)
                window.isReleasedWhenClosed = false; window.contentView = web; window.orderBack(nil); defer { page.close(); window.close() }
                guard await until(120, { page.ready }) else { return false }
                for act in WaitAct.allCases {
                    page.show(act: act, value: 0.5, drafts: [], spot: CGRect(x: 0, y: 0, width: 640, height: 300), night: true, still: false); try await Task.sleep(for: .milliseconds(120))
                    let said = try await web.callAsyncJavaScript(WaitPage.pace, arguments: [:], in: nil, contentWorld: .page) as? String ?? "{}"
                    let n = try JSONDecoder().decode([String: Double].self, from: Data(said.utf8))
                    guard let moves = n["moves"], let wall = n["wall"], moves > 0.002, moves < 1.2, wall <= 6 else { throw CutError("\(act) \(said)") }
                }
                let sane = try await web.callAsyncJavaScript("WAIT.tick(5); WAIT.tick(1); WAIT.tick(40); return [WAIT.E.scene.children.every(o => o.matrixWorld.elements.every(Number.isFinite)), WAIT.size()].every(Boolean)", arguments: [:], in: nil, contentWorld: .page) as? Bool
                return sane == true
            }
            await one("the desk set up ahead of time is the one that gets used, at the new size", limit: 130) {
                WaitPage.getReady(); let page = WaitPage.take(), web = page.open(); defer { page.close() }
                guard WaitPage.take() !== page, web === page.open(), await until(120, { page.ready }) else { return false }
                let window = NSWindow(contentRect: CGRect(x: -9000, y: -9000, width: 1180, height: 700), styleMask: .borderless, backing: .buffered, defer: false)
                window.isReleasedWhenClosed = false; window.contentView = web; window.orderBack(nil); defer { window.close() }
                var wide = 0.0
                for _ in 0..<60 { wide = try await web.callAsyncJavaScript("WAIT.draw(1, .1, 1); return WAIT.cost().size[0] / WAIT.cost().size[1]", arguments: [:], in: nil, contentWorld: .page) as? Double ?? 0; if abs(wide - 1180 / (700 * 0.62 * 1.32)) < 0.03 { return true }; try await Task.sleep(for: .milliseconds(50)) }
                throw CutError("the picture stayed \(wide) wide")
            }
            await one("the little reel has all twelve turns") { ReelSpin.turns.count == 12 }
            await one("every pose of the gibbon is there") { ["hang", "hang-blink", "camera", "film", "sit"].allSatisfy { GibbonPicture.image($0) != nil } }
            await one("every style file loads") { EditStyle.all.count == (Bundle.main.urls(forResourcesWithExtension: "json", subdirectory: "Styles/stories") ?? []).count + (Bundle.main.urls(forResourcesWithExtension: "json", subdirectory: "Styles/films") ?? []).count + 18 && EditStyle.all.count > 90 }
            await one("the film engine is there") { ["film.js", "made.js", "three.js", "index.html", "kit.md"].allSatisfy { FileManager.default.fileExists(atPath: Bundle.main.resourceURL!.appendingPathComponent("Film/\($0)").path) } }
            await one("the Mac is told why the camera and microphone are needed") { ["NSCameraUsageDescription", "NSMicrophoneUsageDescription"].allSatisfy { Bundle.main.object(forInfoDictionaryKey: $0) != nil } }
            await one("the four keys are different") { let all = CaptureHotkeyAction.allCases.map { CaptureHotkeyPreferences.shortcut(for: $0).displayString }; return Set(all).count == all.count }
        }
    }
#endif
