//  install.swift
//  Makes docs/show/install.png: the install window with the icon and the folder in it, for the guide.
//  Drawn, not a screenshot, so it looks the same whatever icon style or theme your Mac is on.
//  swift tools/show/install.swift        from the top of the repo, after tools/installer.sh

import AppKit

let wide: CGFloat = 720, bar: CGFloat = 32, high: CGFloat = 460 + bar, edge: CGFloat = 60
let page = CGContext(data: nil, width: Int(wide + edge * 2) * 2, height: Int(high + edge * 2) * 2, bitsPerComponent: 8, bytesPerRow: 0,
    space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
page.scaleBy(x: 2, y: 2); page.interpolationQuality = .high
NSGraphicsContext.current = NSGraphicsContext(cgContext: page, flipped: false)
let frame = CGRect(x: edge, y: edge, width: wide, height: high), shape = CGPath(roundedRect: frame, cornerWidth: 16, cornerHeight: 16, transform: nil)
page.saveGState()
page.setShadow(offset: CGSize(width: 0, height: -28), blur: 80, color: CGColor(gray: 0, alpha: 0.42))
page.addPath(shape); page.setFillColor(CGColor(gray: 0.14, alpha: 1)); page.fillPath(); page.restoreGState()
page.addPath(shape); page.clip()
// The top left of the window's picture, measured down like Finder does.
func spot(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: edge + x, y: edge + high - bar - y) }
func put(_ image: NSImage, _ x: CGFloat, _ y: CGFloat, _ side: CGFloat) { let p = spot(x, y); image.draw(in: CGRect(x: p.x - side / 2, y: p.y - side / 2, width: side, height: side)) }
func say(_ s: String, _ p: CGPoint, _ font: NSFont, _ colour: NSColor, middle: Bool) {
    let t = NSAttributedString(string: s, attributes: [.font: font, .foregroundColor: colour]), z = t.size()
    t.draw(at: CGPoint(x: middle ? p.x - z.width / 2 : p.x, y: p.y - z.height / 2))
}
NSImage(contentsOfFile: "Looks/installer.tiff")!.draw(in: CGRect(x: edge, y: edge, width: wide, height: 460))
let face = NSImage(contentsOfFile: "Mascot/icon.png")!
put(face, 205, 250, 144); put(NSWorkspace.shared.icon(forFile: "/Applications"), 560, 250, 144)
for (name, x) in [("Gibbon", 205.0), ("Applications", 560.0)] { say(name, spot(x, 338), .systemFont(ofSize: 13), .black, middle: true) }
for (i, c) in [0xFF5F57, 0xFEBC2E, 0x28C840].enumerated() {
    page.setFillColor(CGColor(srgbRed: CGFloat(c >> 16) / 255, green: CGFloat(c >> 8 & 255) / 255, blue: CGFloat(c & 255) / 255, alpha: 1))
    page.fillEllipse(in: CGRect(x: edge + 14 + CGFloat(i) * 21, y: edge + high - bar / 2 - 6, width: 12, height: 12))
}
put(face, 92, -bar / 2, 18); say("Gibbon", CGPoint(x: edge + 105, y: edge + high - bar / 2), .boldSystemFont(ofSize: 13), NSColor(white: 0.72, alpha: 1), middle: false)
try NSBitmapImageRep(cgImage: page.makeImage()!).representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: "docs/show/install.png"))
