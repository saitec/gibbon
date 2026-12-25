//  PassPage.swift
//  What Gibbon needs from macOS, one thing at a time: the one to do now is big, the rest wait below it.

import SwiftUI

struct PassPage: View {
    let passes: Passes
    /// The one that sent the person here, if any.
    var first: Pass?
    @State private var picked: Pass?
    @Environment(\.accessibilityReduceMotion) private var still

    /// The person's pick, then what sent them here, then the first thing that isn't done.
    private var now: Pass? {
        [picked, first].compactMap { $0 }.first { !passes.ok($0) } ?? Pass.allCases.first { !passes.ok($0) && $0 != .keys && passes.state($0) != .gone && passes.state($0) != .locked } ?? (passes.ok(.keys) ? nil : .keys)
    }

    var body: some View {
        VStack(spacing: 10) {
            ForEach(Pass.allCases) { pass in
                if pass == now { Big(pass: pass, passes: passes) } else { Small(pass: pass, state: passes.state(pass)) { picked = pass } }
            }
        }
        .animation(still ? nil : .smooth(duration: 0.35), value: now)
        .animation(still ? nil : .smooth(duration: 0.35), value: passes.states)
    }
}

private struct Small: View {
    let pass: Pass, state: Passes.State, act: () -> Void
    private var word: String {
        switch state { case .ok: "On"; case .ask: "Not yet"; case .off, .stuck: "Off"; case .locked: "Locked"; case .reopen: "Reopen"; case .gone: "None here" }
    }
    var body: some View {
        Button(action: act) {
            HStack(spacing: 14) {
                Image(systemName: pass.icon).font(.system(size: 17, weight: .medium)).foregroundStyle(.secondary).frame(width: 28)
                Text(pass.name).font(.system(size: 16, weight: .semibold))
                Spacer()
                if state == .ok { Image(systemName: "checkmark.circle.fill").font(.system(size: 18)).foregroundStyle(.green) }
                Text(word).font(.system(size: 14, weight: .medium)).foregroundStyle(.secondary)
            }
            .padding(.horizontal, 16).frame(height: 50).background(.primary.opacity(0.05), in: .rect(cornerRadius: 16)).contentShape(.rect)
        }
        .buttonStyle(.plain).allowsHitTesting(state != .ok).accessibilityElement(children: .combine)
    }
}

private struct Big: View {
    let pass: Pass, passes: Passes
    var body: some View {
        let state = passes.state(pass), says = passes.advice(pass)
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top, spacing: 14) {
                Image(systemName: pass.icon).font(.system(size: 20, weight: .semibold)).frame(width: 28, height: 28)
                VStack(alignment: .leading, spacing: 5) {
                    Text(says.title).font(.system(size: 20, weight: .bold))
                    Text(state == .ask ? "\(pass.why) \(says.text)" : says.text).font(.system(size: 14)).foregroundStyle(.secondary).lineSpacing(2).fixedSize(horizontal: false, vertical: true)
                }
            }
            if state == .off || state == .stuck || (state == .ask && pass == .screen) { Switch(pass: pass) }
            if let button = says.button {
                HStack {
                    Spacer()
                    Button { passes.fix(pass) } label: { Label(button, systemImage: says.icon).font(.system(size: 15, weight: .semibold)).padding(.horizontal, 6) }
                        .buttonStyle(.glassProminent).controlSize(.large)
                }
            }
        }
        .padding(16).frame(maxWidth: .infinity, alignment: .leading).background(.primary.opacity(0.08), in: .rect(cornerRadius: 20))
    }
}

/// The switch to look for, drawn the way System Settings shows it.
private struct Switch: View {
    let pass: Pass
    @State private var on = false
    @Environment(\.accessibilityReduceMotion) private var still
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(pass.page).font(.system(size: 12, weight: .semibold)).foregroundStyle(.secondary)
            HStack(spacing: 10) {
                Image(nsImage: NSApp.applicationIconImage).resizable().frame(width: 28, height: 28)
                Text("Gibbon").font(.system(size: 14, weight: .medium))
                Spacer()
                Capsule().fill(on || still ? Color.accentColor : .primary.opacity(0.18)).frame(width: 38, height: 22)
                    .overlay(alignment: on || still ? .trailing : .leading) { Circle().fill(.white).padding(2) }
            }
        }
        .padding(12).background(.background, in: .rect(cornerRadius: 14)).accessibilityHidden(true)
        .task {
            guard !still else { return }
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(on ? 2.2 : 1.1))
                withAnimation(.snappy(duration: 0.3)) { on.toggle() }
            }
        }
    }
}

/// The foot of the pane. When something is in the way, a sheet of glass slides up behind the record button
/// with the gibbon on it, eyes shut while he can't see. Pull it down to say not now.
struct PassSheet<Foot: View>: View {
    var passes = Passes.shared
    @ViewBuilder let foot: Foot
    @State private var pull: CGFloat = 0
    @Environment(\.accessibilityReduceMotion) private var still

    private var spring: Animation { still ? .easeOut(duration: 0.15) : .spring(response: 0.38, dampingFraction: 0.86) }
    var body: some View {
        VStack(spacing: 0) {
            if let pass = passes.trouble {
                Plea(pass: pass, state: passes.state(pass)).id(pass).transition(still ? .opacity : .move(edge: .bottom).combined(with: .opacity))
            }
            foot.padding(8)
        }
        .background {
            if passes.trouble != nil {
                Color.clear.glassEffect(.regular, in: .rect(cornerRadius: 28)).transition(still ? .opacity : .move(edge: .bottom).combined(with: .opacity))
            }
        }
        .overlay(alignment: .top) {
            if passes.trouble != nil { Capsule().fill(.primary.opacity(0.22)).frame(width: 30, height: 5).padding(.top, 7).allowsHitTesting(false).accessibilityHidden(true) }
        }
        .clipShape(.rect(cornerRadius: 28))
        .offset(y: pull)
        .simultaneousGesture(drag, isEnabled: passes.trouble != nil)
        .padding(6).animation(spring, value: passes.trouble)
        .task { await passes.glance() }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in Task { await passes.glance() } }
    }
    /// Down follows the hand, up only gives a little. A quick flick is enough.
    private var drag: some Gesture {
        DragGesture(minimumDistance: 6).onChanged { pull = $0.translation.height > 0 ? $0.translation.height * 0.6 : $0.translation.height * 0.08 }
            .onEnded { end in
                let away = end.predictedEndTranslation.height > 110
                withAnimation(spring) {
                    if away, let pass = passes.trouble { passes.hush(pass) }
                    pull = 0
                }
            }
    }
}

private struct Plea: View {
    let pass: Pass, state: Passes.State
    @State private var over = false
    @Environment(\.accessibilityReduceMotion) private var still

    private var line: String {
        if state == .reopen { return "One nap and I'm in" }
        return switch pass { case .screen: "I can't see your screen"; case .microphone: "I can't hear you"; case .camera: "I can't see you"; case .keys: "I can't see your keys" }
    }
    private var blind: Bool { pass != .microphone && !over }
    private var ask: (String, String) {
        switch state {
        case .reopen: ("Reopen me", "arrow.clockwise")
        case .gone: ("Plug one in", "cable.connector")
        case .locked: ("See why", "lock.fill")
        default: ("Let me in", pass == .microphone ? "ear" : "eye")
        }
    }

    var body: some View {
        Button { OnboardingWindowController.fix(pass) } label: {
            VStack(alignment: .leading, spacing: 8) {
                Text(line).font(.system(size: 25, weight: .bold)).tracking(-0.6).lineSpacing(-2).multilineTextAlignment(.leading).fixedSize(horizontal: false, vertical: true)
                    .frame(width: 128, alignment: .leading)
                Label(ask.0, systemImage: ask.1).font(.system(size: 15, weight: .semibold)).opacity(over ? 1 : 0.7)
            }
            .padding(.leading, 16).padding(.bottom, 12).frame(maxWidth: .infinity, minHeight: 200, maxHeight: 200, alignment: .bottomLeading)
            .background(alignment: .topTrailing) { gibbon }
            .contentShape(.rect)
        }
        .buttonStyle(.plain).accessibilityLabel("\(line). \(ask.0)").accessibilityAction(named: "Not now") { Passes.shared.hush(pass) }
        .contextMenu { Button("Not now") { Passes.shared.hush(pass) } }
        .onHover { over = $0 }
    }
    /// He hangs from the top edge of the sheet, and his feet go behind the record button.
    private var gibbon: some View {
        TimelineView(.animation(minimumInterval: 1 / 30, paused: still || !over)) { now in
            ZStack {
                GibbonPicture(pose: "hang-blink").opacity(blind ? 1 : 0)
                GibbonPicture(pose: "hang").opacity(blind ? 0 : 1)
            }
            .frame(height: 280).rotationEffect(.degrees(still || !over ? 0 : 2.5 * sin(now.date.timeIntervalSinceReferenceDate * 1.6)), anchor: UnitPoint(x: 0.14, y: 0))
        }
        .animation(still ? nil : .easeOut(duration: 0.16), value: blind).offset(x: 12, y: -40)
        .frame(width: 126, height: 200, alignment: .top)
        .mask { LinearGradient(stops: [.init(color: .black, location: 0), .init(color: .black, location: 0.86), .init(color: .clear, location: 1)], startPoint: .top, endPoint: .bottom) }
        .allowsHitTesting(false).accessibilityHidden(true)
    }
}
