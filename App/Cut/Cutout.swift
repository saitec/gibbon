//  Cutout.swift
//  The speaker without the room behind them, worked out on this Mac by Apple's Vision.

import AppKit
import CoreImage.CIFilterBuiltins
import Vision

nonisolated enum Cutout {
    private static let context = CIContext()

    /// Not everyone who presents is a person. Dogs, puppets and gibbons are found as "whatever stands in front".
    enum Speaker { case person, subject }

    /// Vision is sure about people (0.97 and up) and keeps changing its mind about gibbons, so a few moments settle it once for the whole film.
    @concurrent static func speaker(in images: [CGImage]) async -> Speaker {
        let sure = images.compactMap { try? people(in: VNImageRequestHandler(cgImage: $0.small(1280))) }.map(certainty).sorted()
        return sure.isEmpty || sure[sure.count / 2] > 0.965 ? .person : .subject
    }

    @concurrent static func cut(_ speaker: Speaker, from image: CGImage) async throws -> Data {
        let picture = image.small(1280)
        let handler = VNImageRequestHandler(cgImage: picture)
        let mask =
            switch speaker {
            case .person: try people(in: handler)
            case .subject: try subject(in: handler)
            }
        guard let mask else { throw CutError("The speaker could not be cut out.") }
        let person = CIImage(cgImage: picture)
        let shape = CIImage(cvPixelBuffer: mask)
        let blend = CIFilter.blendWithMask()
        blend.inputImage = person
        blend.backgroundImage = CIImage.empty()
        blend.maskImage = shape.transformed(
            by: CGAffineTransform(scaleX: person.extent.width / shape.extent.width, y: person.extent.height / shape.extent.height))
        guard let out = blend.outputImage, let cut = context.createCGImage(out, from: person.extent),
            let data = NSBitmapImageRep(cgImage: cut).representation(using: .png, properties: [:])
        else { throw CutError("The speaker could not be cut out.") }
        return data
    }

    private static func people(in handler: VNImageRequestHandler) throws -> CVPixelBuffer? {
        let ask = VNGeneratePersonSegmentationRequest()
        ask.qualityLevel = .balanced
        ask.outputPixelFormat = kCVPixelFormatType_OneComponent8
        try handler.perform([ask])
        return ask.results?.first?.pixelBuffer
    }

    private static func subject(in handler: VNImageRequestHandler) throws -> CVPixelBuffer? {
        let ask = VNGenerateForegroundInstanceMaskRequest()
        try handler.perform([ask])
        return try ask.results?.first.map { try $0.generateScaledMaskForImage(forInstances: $0.allInstances, from: handler) }
    }

    /// 1 when every point of a mask is a clear yes or no, less when much of it is a maybe.
    private static func certainty(_ mask: CVPixelBuffer) -> Double {
        CVPixelBufferLockBaseAddress(mask, .readOnly)
        defer { CVPixelBufferUnlockBaseAddress(mask, .readOnly) }
        guard let points = CVPixelBufferGetBaseAddress(mask)?.assumingMemoryBound(to: UInt8.self) else { return 0 }
        let row = CVPixelBufferGetBytesPerRow(mask)
        var sum = 0.0
        var squares = 0.0
        for y in 0..<CVPixelBufferGetHeight(mask) {
            for x in 0..<CVPixelBufferGetWidth(mask) {
                let v = Double(points[y * row + x]) / 255
                sum += v
                squares += v * v
            }
        }
        return sum > 0 ? squares / sum : 0
    }
}
