//  Shell.swift
//  Runs one program and waits for it, without ever waiting for ever.

import AVFoundation
import Foundation
import os

nonisolated enum Shell {
    struct Result: Sendable {
        let status: Int32
        let output: Data
        let errors: String
        let timedOut: Bool
    }

    /// The limits that end a run. Reading stops at the end of the output, or here, whichever is first:
    /// a program can leave children behind that hold its output open long after it has gone.
    private final class Gate: Sendable {
        private let state = OSAllocatedUnfairLock(initialState: (shut: false, late: false))
        var isShut: Bool { state.withLock { $0.shut } }
        var isLate: Bool { state.withLock { $0.late } }
        func shut() { state.withLock { $0.shut = true } }
        func markLate() { state.withLock { $0.late = true } }
    }

    @concurrent static func run(_ program: URL, _ arguments: [String], input: String? = nil, in folder: URL, timeout: Double) async throws -> Result {
        let process = Process()
        let out = Pipe()
        let err = Pipe()
        let stdin = Pipe()
        let gate = Gate()
        process.executableURL = program
        process.arguments = arguments
        process.currentDirectoryURL = folder
        // The program must use the person's own sign-in, not one this process happened to be started with.
        var environment = ProcessInfo.processInfo.environment.filter { !$0.key.hasPrefix("CLAUDE") && !$0.key.hasPrefix("ANTHROPIC_") }
        environment["PATH"] = program.deletingLastPathComponent().path + ":/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin"
        process.environment = environment
        process.standardOutput = out
        process.standardError = err
        process.standardInput = stdin
        process.terminationHandler = { _ in DispatchQueue.global().asyncAfter(deadline: .now() + 1) { gate.shut() } }
        // A program that quits before reading everything must not take the app down with it.
        _ = fcntl(stdin.fileHandleForWriting.fileDescriptor, F_SETNOSIGPIPE, 1)
        try Task.checkCancellation()
        try process.run()

        let pen = stdin.fileHandleForWriting
        let text = Data((input ?? "").utf8)
        DispatchQueue.global(qos: .userInitiated).async {
            try? pen.write(contentsOf: text)
            try? pen.close()
        }
        let watchdog = Task.detached {
            try await Task.sleep(for: .seconds(timeout))
            gate.markLate()
            stop(process, gate)
        }
        defer { watchdog.cancel() }
        return try await withTaskCancellationHandler {
            async let output = drain(out, gate)
            async let errors = drain(err, gate)
            let (o, e) = await (output, errors)
            process.waitUntilExit()
            try Task.checkCancellation()
            return Result(status: process.terminationStatus, output: o, errors: String(decoding: e, as: UTF8.self), timedOut: gate.isLate)
        } onCancel: {
            stop(process, gate)
        }
    }

    /// Asks nicely, then insists. The program's own children go with it.
    private static func stop(_ process: Process, _ gate: Gate) {
        let family = descendants(of: process.processIdentifier)
        guard process.isRunning else { return gate.shut() }
        process.terminate()
        family.forEach { kill($0, SIGTERM) }
        DispatchQueue.global().asyncAfter(deadline: .now() + 3) {
            if process.isRunning { kill(process.processIdentifier, SIGKILL) }
            gate.shut()
        }
    }

    private static func descendants(of parent: pid_t) -> [pid_t] {
        var found = [pid_t](repeating: 0, count: 256)
        let count = Int(proc_listchildpids(parent, &found, Int32(found.count * MemoryLayout<pid_t>.size)))
        return found.prefix(max(0, min(count, found.count))).filter { $0 > 0 }.flatMap { [$0] + descendants(of: $0) }
    }

    private static func drain(_ pipe: Pipe, _ gate: Gate) async -> Data {
        await withCheckedContinuation { done in
            DispatchQueue.global(qos: .userInitiated).async {
                let eye = pipe.fileHandleForReading.fileDescriptor
                var all = Data()
                var chunk = [UInt8](repeating: 0, count: 65_536)
                var watch = pollfd(fd: eye, events: Int16(POLLIN), revents: 0)
                while true {
                    let ready = poll(&watch, 1, 200)
                    if ready > 0 {
                        let n = read(eye, &chunk, chunk.count)
                        if n <= 0 { break }
                        all.append(contentsOf: chunk[0..<n])
                    } else if ready < 0, errno != EINTR {
                        break
                    } else if gate.isShut {
                        break
                    }
                }
                done.resume(returning: all)
            }
        }
    }
}

#if DEBUG
    /// `--shell-check`: a child that outlives its parent, a program that never reads, and one that will not stop.
    nonisolated enum ShellCheck {
        static func run() async -> Bool {
            let sh = URL(fileURLWithPath: "/bin/sh")
            let here = FileManager.default.temporaryDirectory
            var good = true
            func check(_ name: String, under limit: Double, _ work: () async throws -> Bool) async {
                let began = Date()
                let passed = (try? await work()) ?? false
                let took = Date().timeIntervalSince(began)
                let fine = passed && took < limit
                print(fine ? "pass" : "FAIL", name, String(format: "%.1f s", took))
                good = good && fine
            }
            await check("a child left behind does not hold the answer", under: 4) {
                let r = try await Shell.run(sh, ["-c", "sleep 60 & echo hello"], in: here, timeout: 30)
                return String(decoding: r.output, as: UTF8.self) == "hello\n" && !r.timedOut
            }
            await check("quitting before reading 4 MB is survived", under: 4) {
                let r = try await Shell.run(sh, ["-c", "exit 3"], input: String(repeating: "x", count: 4_000_000), in: here, timeout: 30)
                return r.status == 3
            }
            await check("the time limit holds, and says so", under: 7) {
                let r = try await Shell.run(sh, ["-c", "trap '' TERM; sleep 60 & while :; do sleep 1; done"], in: here, timeout: 1)
                return r.timedOut
            }
            await check("4 MB goes in and comes out", under: 10) {
                let r = try await Shell.run(
                    URL(fileURLWithPath: "/bin/cat"), [], input: String(repeating: "y", count: 4_000_000), in: here, timeout: 30)
                return r.output.count == 4_000_000
            }
            await check("cancelling ends it", under: 5) {
                let job = Task { try await Shell.run(sh, ["-c", "sleep 60"], in: here, timeout: 60) }
                try await Task.sleep(for: .milliseconds(300))
                job.cancel()
                do {
                    _ = try await job.value
                    return false
                } catch { return true }
            }
            await check("the camera is asked for a wide picture, never a tall one", under: 1) {
                let link = [(736, 1280), (1080, 1920), (1088, 1920), (1280, 720), (1920, 1080), (1920, 1440), (3840, 2160)]
                let mac = [(1920, 1080), (1280, 720), (1080, 1920), (1760, 1328), (640, 480), (1552, 1552)]
                func pick(_ list: [(Int, Int)]) -> Int? { AVCaptureDevice.widest(list.map { (width: $0.0, height: $0.1) }) }
                return pick(link) == 4 && pick(mac) == 0 && pick([(1080, 1920), (3840, 2160)]) == 1 && pick([(1080, 1920)]) == nil
            }
            return good
        }
    }
#endif
