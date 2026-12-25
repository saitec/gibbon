//  ScrubLine.swift
//  One plain line to move through a film with, and dots where somebody said something. It never shows cuts, tracks or anything to trim.

import SwiftUI

struct ScrubLine: View {
    struct Dot: Identifiable, Equatable {
        let id: UUID, at: Double, open: Bool
    }
    let time: Double, length: Double
    var dots: [Dot] = []
    /// Moving over the line shows that moment, without a click.
    var skims = false
    var tint = AnyShapeStyle(.primary)
    let move: (Double) -> Void
    /// Let go, or clicked, here.
    var stop: (Double) -> Void = { _ in }
    var open: (UUID) -> Void = { _ in }
    @State private var over = false

    /// Where on the film a place on the line is.
    nonisolated static func moment(_ x: Double, width: Double, length: Double) -> Double { width > 0 && length > 0 ? min(1, max(0, x / width)) * length : 0 }
    /// The dot under the pointer, if there is one.
    nonisolated static func dot(_ dots: [(UUID, Double)], near x: Double, width: Double, length: Double) -> UUID? {
        dots.map { ($0.0, abs($0.1 / max(0.01, length) * width - x)) }.filter { $0.1 <= 9 }.min { $0.1 < $1.1 }?.0
    }

    var body: some View {
        GeometryReader { room in
            let width = room.size.width
            let here = width * min(1, max(0, time / max(0.01, length)))
            ZStack(alignment: .leading) {
                Capsule().fill(tint).opacity(0.2).frame(height: over ? 7 : 5)
                Capsule().fill(tint).opacity(0.75).frame(width: max(5, here), height: over ? 7 : 5)
                ForEach(dots) { dot in
                    Circle().fill(dot.open ? AnyShapeStyle(.tint) : AnyShapeStyle(.background)).overlay { Circle().strokeBorder(.tint, lineWidth: 2.5) }.frame(width: 14, height: 14)
                        .offset(x: min(width - 14, max(0, width * dot.at / max(0.01, length) - 7)))
                }
                Capsule().fill(tint).frame(width: 4, height: 22).offset(x: min(width - 4, max(0, here - 2)))
            }
            .frame(maxHeight: .infinity).contentShape(.rect)
            .gesture(
                DragGesture(minimumDistance: 0).onChanged { move(Self.moment($0.location.x, width: width, length: length)) }.onEnded { end in
                    let still = abs(end.translation.width) < 4
                    if still, let dot = Self.dot(dots.map { ($0.id, $0.at) }, near: end.location.x, width: width, length: length) { open(dot) } else {
                        stop(Self.moment(end.location.x, width: width, length: length))
                    }
                }
            )
            .onContinuousHover { phase in
                if case .active(let point) = phase {
                    over = true
                    if skims { move(Self.moment(point.x, width: width, length: length)) }
                } else { over = false }
            }
        }
        .frame(height: 30).animation(.easeOut(duration: 0.12), value: over)
        .accessibilityElement().accessibilityLabel("Time").accessibilityValue("\(clock(time)) of \(clock(length))").accessibilityAdjustableAction { way in
            move(min(length, max(0, time + (way == .increment ? 5 : -5))))
        }
    }
}
