//  Sheet.swift
//  Many small pictures on one, each with its label, so a model or a person can see a whole film at once.

import AppKit

enum Sheet {
    /// Small numbered pictures, for a card that plays them.
    static func stills(_ pictures: [CGImage], into folder: URL) throws {
        try? FileManager.default.removeItem(at: folder)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        for (index, picture) in pictures.enumerated() {
            let size = CGSize(width: 356, height: 200)
            let scale = max(size.width / Double(picture.width), size.height / Double(picture.height))
            let w = Double(picture.width) * scale
            let h = Double(picture.height) * scale
            guard
                let context = CGContext(
                    data: nil, width: Int(size.width), height: Int(size.height), bitsPerComponent: 8, bytesPerRow: 0,
                    space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)
            else { continue }
            context.interpolationQuality = .high
            context.draw(picture, in: CGRect(x: (size.width - w) / 2, y: (size.height - h) / 2, width: w, height: h))
            guard let small = context.makeImage() else { continue }
            try NSBitmapImageRep(cgImage: small).representation(using: .jpeg, properties: [.compressionFactor: 0.72])?.write(
                to: folder.appendingPathComponent(String(format: "%02d.jpg", index)))
        }
    }

    static func write(_ pictures: [(String, CGImage)], columns: Int, cell: CGSize, to url: URL) throws {
        let rows = (pictures.count + columns - 1) / columns
        let size = CGSize(width: cell.width * Double(columns), height: cell.height * Double(rows))
        guard
            let bitmap = NSBitmapImageRep(
                bitmapDataPlanes: nil, pixelsWide: Int(size.width), pixelsHigh: Int(size.height), bitsPerSample: 8, samplesPerPixel: 4,
                hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0),
            let context = NSGraphicsContext(bitmapImageRep: bitmap)
        else { throw CutError("Could not draw the contact sheet.") }
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = context
        NSColor.darkGray.setFill()
        NSRect(origin: .zero, size: size).fill()
        for (index, picture) in pictures.enumerated() {
            let x = Double(index % columns) * cell.width
            let y = size.height - Double(index / columns + 1) * cell.height
            let room = cell.height - 26
            let scale = min((cell.width - 6) / Double(picture.1.width), room / Double(picture.1.height))
            let w = Double(picture.1.width) * scale
            let h = Double(picture.1.height) * scale
            context.cgContext.draw(picture.1, in: CGRect(x: x + (cell.width - w) / 2, y: y + (room - h) / 2, width: w, height: h))
            (picture.0 as NSString).draw(
                at: NSPoint(x: x + 8, y: y + cell.height - 23),
                withAttributes: [.font: NSFont.systemFont(ofSize: 15, weight: .semibold), .foregroundColor: NSColor.white])
        }
        NSGraphicsContext.restoreGraphicsState()
        try bitmap.representation(using: .jpeg, properties: [.compressionFactor: 0.8])?.write(to: url)
    }
}
