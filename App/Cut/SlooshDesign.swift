//  SlooshDesign.swift
//  The Sloosh design system, version 6, in SwiftUI: yellow and ink, Outfit, keycap buttons that press onto their lip.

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
    static let yellow = Color(rgb: 0xFECC15), lip = Color(rgb: 0xAF8705), ink = Color(rgb: 0x0A0A0A)
    static let ground = Color(light: 0xFAFAFA, dark: 0x0A0A0A), card = Color(light: 0xFFFFFF, dark: 0x171717),
        quiet = Color(light: 0xF0F0F0, dark: 0x1F1F1F)
    static let words = Color(light: 0x0A0A0A, dark: 0xFAFAFA), soft = Color(light: 0x5C5C5C, dark: 0xA3A3A3),
        line = Color(light: 0xE5E5E5, dark: 0x2E2E2E)
    /// The picked ring. Yellow on white is too faint, so light mode uses the deep one.
    static let ring = Color(light: 0x826202, dark: 0xFECC15)

    /// Outfit ships inside the app. If it is missing, the system face stands in.
    static let hasFont: Bool =
        Bundle.main.url(forResource: "Outfit", withExtension: "ttf").map { CTFontManagerRegisterFontsForURL($0 as CFURL, .process, nil) } ?? false
}

extension Font {
    static func sloosh(_ size: CGFloat, _ weight: Font.Weight = .regular) -> Font {
        Sloosh.hasFont ? .custom("Outfit", fixedSize: size).weight(weight) : .system(size: size, weight: weight)
    }
}

/// A key on a keyboard: a flat face on a darker lip. Pressing it moves the face down onto the lip.
struct Keycap: ButtonStyle {
    enum Tone { case yellow, plain }
    var tone = Tone.plain, tall = false
    @Environment(\.isEnabled) private var enabled

    func makeBody(configuration: Configuration) -> some View {
        let lip: CGFloat = tall ? 4 : 3
        let round: CGFloat = tall ? 10 : 8
        let down = configuration.isPressed ? lip - 1 : 0
        configuration.label
            .font(.sloosh(tall ? 14 : 13, .semibold)).lineLimit(1).labelStyle(IconFirst())
            .foregroundStyle(tone == .yellow ? Sloosh.ink : Sloosh.words)
            .padding(.horizontal, tall ? 14 : 10).frame(height: tall ? 34 : 27)
            .background(tone == .yellow ? Sloosh.yellow : Color(light: 0xEAEAEA, dark: 0x2A2A2A), in: .rect(cornerRadius: round))
            .offset(y: down).padding(.bottom, lip)
            .background(alignment: .bottom) {
                RoundedRectangle(cornerRadius: round).fill(tone == .yellow ? Sloosh.lip : Color(light: 0xA3A3A3, dark: 0x525252)).padding(.top, lip)
            }
            .opacity(enabled ? 1 : 0.45).contentShape(.rect)
            .animation(.easeOut(duration: 0.08), value: configuration.isPressed)
    }

    private struct IconFirst: LabelStyle {
        func makeBody(configuration: Configuration) -> some View {
            HStack(spacing: 6) {
                configuration.icon.font(.system(size: 12, weight: .semibold))
                configuration.title
            }
        }
    }
}

/// A small choice that opens a list. Looks like a pill, because it is not an action.
struct Pill<Items: View>: View {
    let title: String, icon: String
    @ViewBuilder let items: Items
    var body: some View {
        Menu {
            items
        } label: {
            HStack(spacing: 5) {
                Image(systemName: icon).font(.system(size: 11, weight: .medium))
                Text(title).font(.sloosh(13, .medium)).lineLimit(1)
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

/// Bare clay on black disappears, so in the window the gibbon always sits on Sloosh yellow.
struct GibbonDisc: View {
    let pose: String, size: CGFloat
    var body: some View {
        Circle().fill(Sloosh.yellow).frame(width: size, height: size).overlay(alignment: .bottom) {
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
