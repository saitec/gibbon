//  MadeMedia.swift
//  Pictures and clips Sloosh made, fetched once and kept beside the take.

import AVFoundation
import AppKit

nonisolated struct MadeMedia: Sendable {
    let type: String, file: URL, width, height, seconds: Double, cutout: Bool

    /// Only from Sloosh's own addresses, only pictures and videos, and only into this take's folder.
    static func fetch(_ address: String, name: String, type: String, cutout: Bool, into folder: URL) async throws -> MadeMedia {
        guard let url = URL(string: address), Sloosh.trusts(url) else { throw CutError("Sloosh returned an address Gibbon does not know.") }
        let (file, response) = try await URLSession.shared.download(from: url, delegate: Guard())
        defer { try? FileManager.default.removeItem(at: file) }
        let size = (try? file.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? .max
        guard (response as? HTTPURLResponse)?.statusCode == 200, size <= Guard.limit else {
            throw CutError("A picture from Sloosh could not be downloaded.")
        }
        let ending = type == "video" ? "mp4" : (["png", "jpg", "jpeg", "webp"].first { url.pathExtension.lowercased() == $0 } ?? "png")
        let home = folder.appendingPathComponent("\(name).\(ending)")
        try? FileManager.default.removeItem(at: home)
        try FileManager.default.moveItem(at: file, to: home)
        return try await read(home, type: type, cutout: cutout)
    }

    static func read(_ file: URL, type: String, cutout: Bool) async throws -> MadeMedia {
        if type == "video" {
            let asset = AVURLAsset(url: file)
            guard let track = try await asset.loadTracks(withMediaType: .video).first else { throw CutError("A clip from Sloosh could not be read.") }
            let size = try await track.load(.naturalSize)
            let length = try await asset.load(.duration).seconds
            return MadeMedia(type: type, file: file, width: size.width, height: size.height, seconds: length, cutout: false)
        }
        guard let source = CGImageSourceCreateWithURL(file as CFURL, nil), let image = CGImageSourceCreateImageAtIndex(source, 0, nil) else {
            throw CutError("A picture from Sloosh could not be read.")
        }
        return MadeMedia(type: type, file: file, width: Double(image.width), height: Double(image.height), seconds: 0, cutout: cutout)
    }

    func still() async -> CGImage? {
        if type == "video" {
            let eye = AVAssetImageGenerator(asset: AVURLAsset(url: file))
            return try? await eye.image(at: CMTime(seconds: seconds / 2, preferredTimescale: 600)).image
        }
        return CGImageSourceCreateWithURL(file as CFURL, nil).flatMap { CGImageSourceCreateImageAtIndex($0, 0, nil) }
    }
    var plain: [String: Any] { ["type": type, "file": file.lastPathComponent, "cutout": cutout] }

    /// Keeps a download on Sloosh's own addresses, through every redirect, and stops one that is too big while it is still coming.
    private final class Guard: NSObject, URLSessionDownloadDelegate {
        static let limit = 300_000_000
        func urlSession(
            _ session: URLSession, task: URLSessionTask, willPerformHTTPRedirection response: HTTPURLResponse, newRequest request: URLRequest,
            completionHandler: @escaping @Sendable (URLRequest?) -> Void
        ) { completionHandler(Sloosh.trusts(request.url) ? request : nil) }
        func urlSession(
            _ session: URLSession, downloadTask task: URLSessionDownloadTask, didWriteData bytes: Int64, totalBytesWritten written: Int64,
            totalBytesExpectedToWrite expected: Int64
        ) { if written > Self.limit { task.cancel() } }
        func urlSession(_ session: URLSession, downloadTask task: URLSessionDownloadTask, didFinishDownloadingTo file: URL) {}
    }
}
