//  SlooshDesign.swift
//  Colours, the glass button, and the gibbon.

import AppKit
import SwiftUI

extension Color {
    init(rgb: UInt32) { self.init(.sRGB, red: Double(rgb >> 16 & 255) / 255, green: Double(rgb >> 8 & 255) / 255, blue: Double(rgb & 255) / 255) }
    init(light: UInt32, dark: UInt32) {
        self.init(
            nsColor: NSColor(name: nil) {
                $0.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua ? NSColor(Color(rgb: dark)) : NSColor(Color(rgb: light))
            })
    }
}

extension Sloosh {
    /// Yellow is for the icon and the films. The window uses the Mac's own glass and accent colour.
    static let yellow = Color(rgb: 0xFECC15), ink = Color(rgb: 0x0A0A0A)
    static let card = Color.primary.opacity(0.06), quiet = Color.primary.opacity(0.09), line = Color.primary.opacity(0.14)
    static let words = Color.primary, soft = Color.secondary, ring = Color.accentColor
}

/// The Mac's glass button. `main` is the one thing to press next.
struct GlassKey: PrimitiveButtonStyle {
    var main = false, tall = false
    @MainActor func makeBody(configuration: Configuration) -> some View {
        let button = Button(role: configuration.role, action: configuration.trigger) {
            configuration.label.font(.system(size: tall ? 15 : 13, weight: .semibold)).lineLimit(1)
        }.controlSize(tall ? .extraLarge : .large)
        #if DEBUG
            if main, Sloosh.flat { return AnyView(button.buttonStyle(.borderedProminent).buttonBorderShape(.capsule)) }
            return AnyView(Group { if main { button.buttonStyle(.glassProminent) } else { button.buttonStyle(.glass) } })
        #else
        if main { button.buttonStyle(.glassProminent) } else { button.buttonStyle(.glass) }
        #endif
    }
}

/// A small choice that opens a list. Looks like a pill, because it is not an action.
struct Pill<Items: View>: View {
    let title: String, icon: String
    /// Takes the icon's place.
    var mark: Mark?
    @ViewBuilder let items: Items
    var body: some View {
        Menu {
            items
        } label: {
            HStack(spacing: 5) {
                if let mark { mark } else { Image(systemName: icon).font(.system(size: 11, weight: .medium)) }
                Text(title).font(.system(size: 13, weight: .medium)).lineLimit(1)
                Image(systemName: "chevron.down").font(.system(size: 8, weight: .bold)).foregroundStyle(Sloosh.soft)
            }
            .foregroundStyle(Sloosh.words).padding(.horizontal, 10).frame(height: 28).background(Sloosh.quiet, in: .rect(cornerRadius: 10))
            .contentShape(.rect)
        }
        .menuStyle(.button).buttonStyle(.plain).menuIndicator(.hidden).fixedSize()
    }
}

/// One of the gibbon's poses.
struct GibbonPicture: View {
    let pose: String
    private static var kept: [String: NSImage] = [:]
    static func image(_ pose: String) -> NSImage? {
        if let image = kept[pose] { return image }
        let image = Bundle.main.url(forResource: pose, withExtension: "webp", subdirectory: "Mascot").flatMap(NSImage.init(contentsOf:))
        kept[pose] = image
        return image
    }
    var body: some View { if let image = Self.image(pose) { Image(nsImage: image).resizable().scaledToFit().accessibilityHidden(true) } }
}

/// Bare clay on black disappears, so in the window the gibbon always sits on a bright disc.
struct GibbonDisc: View {
    let pose: String, size: CGFloat
    var body: some View {
        Circle().fill(Color(light: 0xFFFFFF, dark: 0xE9E9EC).gradient.opacity(0.9)).frame(width: size, height: size).overlay(alignment: .bottom) {
            GibbonPicture(pose: pose).frame(height: size * 0.8).padding(.bottom, size * 0.08)
        }.clipShape(.circle)
    }
}

/// Hangs from the top edge by one hand, sways, and blinks now and then. This is what waiting looks like.
struct HangingGibbon: View {
    let height: CGFloat
    @Environment(\.accessibilityReduceMotion) private var still
    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / 30, paused: still)) { now in
            let t = now.date.timeIntervalSinceReferenceDate
            GibbonPicture(pose: !still && t.truncatingRemainder(dividingBy: 5) < 0.22 ? "hang-blink" : "hang")
                .frame(height: height).rotationEffect(.degrees(still ? 0 : 8 * sin(t * 1.9)), anchor: UnitPoint(x: 0.14, y: 0))
        }
    }
}

extension View {
    /// The Mac's own glass. A page with glass on it can't be photographed by the page itself, so the pictures for checking a layout (FLAT=1) use plain material.
    @ViewBuilder func glass(_ shape: some Shape) -> some View {
        #if DEBUG
            if Sloosh.flat { background(.regularMaterial, in: shape) } else { glassEffect(.regular, in: shape) }
        #else
            glassEffect(.regular, in: shape)
        #endif
    }
}
#if DEBUG
    extension Sloosh { static let flat = ProcessInfo.processInfo.environment["FLAT"] != nil }
#endif
