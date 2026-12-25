//
//  OnboardingView.swift
//  Gibbon
//
//  The welcome window's layout: one column with each step's real
//  controls. Lines of a new step slide and focus in from a blur,
//  one after another, in the direction the user is going.
//

import AppKit
import SwiftUI

struct OnboardingView: View {
    let model: OnboardingModel
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        OnboardingColumn(model: model)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .ignoresSafeArea()
        .background(Color(nsColor: .windowBackgroundColor))
        .animation(reduceMotion ? nil : .smooth(duration: 0.5), value: model.step)
        .onAppear {
            model.passes.beginWatching()
            model.reloadShortcuts()
        }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in Task { await model.passes.back() } }
        .onDisappear { model.passes.endWatching() }
    }
}

// MARK: - Column

private struct OnboardingColumn: View {
    let model: OnboardingModel
    @Namespace private var logoSpace

    private static let logoHeight: CGFloat = 112
    private static let badgeHeight: CGFloat = 36

    var body: some View {
        let step = model.fixing ? OnboardingStep.permissions : model.step
        let isWelcome = step == .welcome
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                // Where the logo rests once the title page is behind us.
                Color.clear
                    .frame(width: Self.badgeHeight, height: Self.badgeHeight)
                    .matchedGeometryEffect(id: "logo.badge", in: logoSpace)
                Spacer()
                StepTicks(step: step)
                    .opacity(isWelcome || model.fixing ? 0 : 1)
            }
            .padding(.bottom, 20)

            content(for: step)

            Spacer(minLength: 0)

            BottomBar(model: model)
        }
        .padding(.horizontal, 44)
        .padding(.top, 52)
        .padding(.bottom, 30)
        .overlay {
            // One gibbon for the whole flow: big on the title page, then he
            // moves up into the corner.
            Image(nsImage: NSApp.applicationIconImage).resizable().frame(width: Self.logoHeight, height: Self.logoHeight).accessibilityHidden(true)
                .scaleEffect(isWelcome ? 1 : Self.badgeHeight / Self.logoHeight)
                .matchedGeometryEffect(
                    id: isWelcome ? "logo.hero" : "logo.badge",
                    in: logoSpace,
                    properties: .position,
                    isSource: false
                )
                .animation(.boundedSpring(duration: 0.6, bounce: 0.18), value: isWelcome)
        }
    }

    private var ready: Bool { model.passes.ok(.screen) && model.passes.ok(.microphone) }

    @ViewBuilder
    private func content(for step: OnboardingStep) -> some View {
        // Each case is its own branch, so every line of a step leaves and
        // arrives with its own transition.
        VStack(alignment: .leading, spacing: 0) {
            switch step {
            case .welcome:
                VStack(spacing: 0) {
                    // The logo itself is drawn over the column, so it can
                    // travel to the corner; this holds its place.
                    Color.clear
                        .frame(width: Self.logoHeight, height: Self.logoHeight)
                        .matchedGeometryEffect(id: "logo.hero", in: logoSpace)
                    Text("Gibbon")
                        .font(.system(size: 28, weight: .bold))
                        .foregroundStyle(Palette.label)
                        .padding(.top, 34)
                        .reveal(1, model)
                    Text("Hit record and talk. Gibbon turns it into a film.")
                        .font(.system(size: 14))
                        .foregroundStyle(Palette.secondaryLabel)
                        .multilineTextAlignment(.center)
                        .padding(.top, 6)
                        .reveal(2, model)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                // Reaches up over the top row, so the title page sits just
                // above the window's middle.
                .padding(.top, -50)

            case .permissions:
                Header(
                    title: ready ? "All set" : "Let Gibbon in",
                    subtitle: ready ? "Gibbon can see and hear. Time to record something." : "Your Mac keeps apps out until you say yes. It takes a minute."
                )
                .reveal(0, model)
                PassPage(passes: model.passes, first: model.first)
                    .padding(.top, 22)
                    .reveal(1, model)

            case .shortcuts:
                Header(
                    title: "Shortcuts",
                    subtitle: "They work in every app. Press one now to try it, or click it to change it."
                )
                .reveal(0, model)
                ShortcutsGroup(model: model)
                    .padding(.top, 24)
                    .reveal(1, model)

            case .defaults:
                Header(
                    title: "Defaults",
                    subtitle: "What happens after every capture, and how Gibbon runs."
                )
                .reveal(0, model)
                AfterCaptureGroup(model: model)
                    .padding(.top, 24)
                    .reveal(1, model)
                AppGroup(model: model)
                    .padding(.top, 18)
                    .reveal(2, model)

            case .done:
                let key = model.shortcut(for: .quickScreen).displayTokens.joined()
                Header(
                    title: "You're set",
                    subtitle: "Gibbon lives in the menu bar. Press \(key) in any app to record your screen."
                )
                .reveal(0, model)
                SummaryGroup(model: model)
                    .padding(.top, 24)
                    .reveal(1, model)
                Footnote("All of this is in Settings too.")
                    .padding(.top, 12)
                    .reveal(2, model)
            }
        }
    }
}

// MARK: - Reveal

private extension View {
    /// Each line of a new step slides and focuses in a beat after the one
    /// above it; leaving, they all go at once.
    func reveal(_ index: Int, _ model: OnboardingModel) -> some View {
        modifier(RevealModifier(index: index, direction: model.direction))
    }
}

private struct RevealModifier: ViewModifier {
    let index: Int
    let direction: CGFloat
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content.transition(
            reduceMotion ? .opacity : .asymmetric(
                insertion: AnyTransition(.blurReplace)
                    .combined(with: .offset(x: 22 * direction))
                    .animation(.boundedSpring(duration: 0.55, bounce: 0.16).delay(0.14 + Double(index) * 0.06)),
                removal: AnyTransition(.blurReplace)
                    .combined(with: .offset(x: -12 * direction))
                    .animation(.easeIn(duration: 0.16))
            )
        )
    }
}

// MARK: - Chrome

/// Where the user is: one tick per step, the current one long.
private struct StepTicks: View {
    let step: OnboardingStep

    var body: some View {
        HStack(spacing: 5) {
            ForEach(OnboardingStep.allCases.filter { $0 != .welcome }) { item in
                Capsule()
                    .fill(color(for: item))
                    .frame(width: item == step ? 22 : 7, height: 5)
            }
        }
        .animation(.boundedSpring(duration: 0.5, bounce: 0.25), value: step)
    }

    private func color(for item: OnboardingStep) -> Color {
        if step == .done || item == step { return Palette.accent }
        return item.rawValue < step.rawValue ? Palette.tertiaryLabel : Palette.hairline
    }
}

private struct Header: View {
    let title: String
    let subtitle: String

    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            Text(title)
                .font(.system(size: 26, weight: .bold))
                .foregroundStyle(Palette.label)
            Text(subtitle)
                .font(.system(size: 13.5))
                .lineSpacing(2)
                .foregroundStyle(Palette.secondaryLabel)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

private struct Footnote: View {
    let text: String
    init(_ text: String) { self.text = text }

    var body: some View {
        Text(text)
            .font(.system(size: 11.5))
            .lineSpacing(2)
            .foregroundStyle(Palette.secondaryLabel)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, 4)
    }
}

private struct BottomBar: View {
    let model: OnboardingModel

    var body: some View {
        let step = model.fixing ? .permissions : model.step
        let canSkip = step == .permissions && !model.passes.ok(.screen)
        HStack {
            if step != .welcome, !model.fixing {
                BackButton { model.back() }
                    .transition(.opacity)
            }
            Spacer()
            OnboardingButton(
                title: model.fixing ? (canSkip ? "Later" : "Done") : title(step, canSkip: canSkip),
                isProminent: !canSkip
            ) { model.advance() }
            .keyboardShortcut(.defaultAction)
        }
        .frame(height: 34)
    }

    private func title(_ step: OnboardingStep, canSkip: Bool) -> String {
        switch step {
        case .welcome: "Get Started"
        case .done: "Open Library"
        case .permissions where canSkip: "Skip for Now"
        default: "Continue"
        }
    }
}

private struct BackButton: View {
    let action: () -> Void
    @State private var isHovering = false

    var body: some View {
        Button(action: action) {
            Label("Back", systemImage: "chevron.left")
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(isHovering ? Palette.label : Palette.secondaryLabel)
                .padding(.horizontal, 10)
                .frame(height: 30)
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .padding(.leading, -10)
        .onHover { isHovering = $0 }
        .animation(.hover, value: isHovering)
    }
}

/// The step's way forward, in the Mac's own glass.
struct OnboardingButton: View {
    let title: String
    var isProminent = false
    let action: () -> Void

    var body: some View {
        let label = Text(title).font(.system(size: 14, weight: .semibold)).frame(minWidth: 110)
        if isProminent {
            Button(action: action) { label }.buttonStyle(.glassProminent).controlSize(.large)
        } else {
            Button(action: action) { label }.buttonStyle(.glass).controlSize(.large)
        }
    }
}

// MARK: - Groups

/// A titled, rounded group of rows with hairlines between them, the way a
/// Settings form reads.
private struct OnboardingGroup<Content: View>: View {
    var title: String? = nil
    @ViewBuilder var content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            if let title {
                Text(title)
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundStyle(Palette.secondaryLabel)
                    .padding(.leading, 4)
            }
            VStack(spacing: 0) {
                Group(subviews: content()) { rows in
                    ForEach(rows) { row in
                        if row.id != rows.first?.id {
                            Rectangle()
                                .fill(Palette.hairline)
                                .frame(height: 0.5)
                                .padding(.leading, 46)
                        }
                        row
                    }
                }
            }
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(Palette.fill)
            )
        }
    }
}

private struct OnboardingRow<Trailing: View>: View {
    let symbol: String
    let title: String
    var detail: String? = nil
    var mark: Bool = false
    @ViewBuilder var trailing: () -> Trailing

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: symbol)
                .font(.system(size: 13.5, weight: .medium))
                .foregroundStyle(Palette.secondaryLabel)
                .frame(width: 20)

            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text(title)
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(Palette.label)
                    if mark {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 11.5, weight: .semibold))
                            .foregroundStyle(Palette.success)
                            .transition(.blurPop)
                    }
                }
                if let detail {
                    Text(detail)
                        .font(.system(size: 11.5))
                        .foregroundStyle(Palette.secondaryLabel)
                        .lineLimit(1)
                        .truncationMode(.middle)
                        .contentTransition(.opacity)
                }
            }

            Spacer(minLength: 10)

            trailing()
        }
        .padding(.horizontal, 14)
        .padding(.vertical, detail == nil ? 0 : 7)
        .frame(minHeight: 38)
        .animation(.pop, value: mark)
    }
}

private struct RowToggle: View {
    let isOn: Bool
    let set: (Bool) -> Void

    var body: some View {
        Toggle("", isOn: Binding(get: { isOn }, set: set))
            .labelsHidden()
            .toggleStyle(.switch)
            .controlSize(.small)
    }
}

// MARK: - Shortcuts

private struct ShortcutsGroup: View {
    let model: OnboardingModel

    @State private var recorder = HotkeyShortcutRecorder()
    @State private var recordingAction: CaptureHotkeyAction?
    @State private var errorMessage: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            OnboardingGroup {
                ForEach(OnboardingModel.shortcutOrder) { action in
                    row(for: action)
                }
            }

            hint
                .font(.system(size: 11.5))
                .padding(.horizontal, 4)
                .contentTransition(.opacity)
                .motion(.morphQuick, value: recordingAction)
        }
        .onAppear(perform: configureRecorder)
        .onDisappear {
            recorder.stop()
            recordingAction = nil
        }
    }

    @ViewBuilder
    private var hint: some View {
        if let errorMessage {
            Text(errorMessage)
                .foregroundStyle(Palette.record)
        } else if recordingAction != nil {
            Text("Press a key combination with at least one modifier. Esc cancels.")
                .foregroundStyle(Palette.secondaryLabel)
        } else {
            Text("A tick means it worked.")
                .foregroundStyle(Palette.secondaryLabel)
        }
    }

    private func row(for action: CaptureHotkeyAction) -> some View {
        let shortcut = model.shortcut(for: action)
        let isRecording = recorder.isRecording && recordingAction == action
        return OnboardingRow(
            symbol: action.onboardingSymbol,
            title: action.onboardingTitle,
            mark: model.tried.contains(action)
        ) {
            HStack(spacing: Space.m) {
                if shortcut != action.defaultShortcut, !isRecording {
                    InspectorResetButton(help: "Restore the default shortcut") {
                        apply(action.defaultShortcut, to: action)
                    }
                    .transition(.blurPop)
                }
                SettingsShortcutWell(tokens: shortcut.displayTokens, isRecording: isRecording) {
                    toggleRecording(for: action)
                }
            }
            .motion(.morphQuick, value: shortcut)
        }
    }

    private func toggleRecording(for action: CaptureHotkeyAction) {
        errorMessage = nil
        if recorder.isRecording && recordingAction == action {
            recorder.stop()
            recordingAction = nil
            return
        }
        recorder.stop()
        recordingAction = action
        recorder.start()
    }

    private func configureRecorder() {
        recorder.onShortcutRecorded = { shortcut in
            guard let recordingAction else { return }
            apply(shortcut, to: recordingAction)
        }
        recorder.onCancel = { recordingAction = nil }
    }

    private func apply(_ shortcut: HotkeyShortcut, to action: CaptureHotkeyAction) {
        defer {
            recorder.stop()
            recordingAction = nil
        }
        if let conflict = CaptureHotkeyPreferences.conflictingAction(for: shortcut, excluding: action) {
            errorMessage = "\(shortcut.displayString) is already set for \(conflict.onboardingTitle)."
            NSSound.beep()
            return
        }
        do {
            try HotkeyManager.shared.setShortcut(shortcut, for: action)
            errorMessage = nil
        } catch {
            errorMessage = "\(error.localizedDescription) The previous shortcut is kept."
            NSSound.beep()
        }
        model.reloadShortcuts()
    }
}

// MARK: - Defaults

private struct AfterCaptureGroup: View {
    let model: OnboardingModel

    var body: some View {
        OnboardingGroup(title: "After a capture") {
            ForEach(OnboardingModel.routeOrder) { action in
                if action == .save {
                    OnboardingRow(
                        symbol: action.onboardingSymbol,
                        title: action.onboardingTitle,
                        detail: model.exportFolder.abbreviatedPath
                    ) {
                        HStack(spacing: Space.m) {
                            SettingsButton("Choose…") { model.chooseExportFolder() }
                            RowToggle(isOn: model.isOn(action)) { model.set(action, $0) }
                        }
                    }
                } else {
                    OnboardingRow(symbol: action.onboardingSymbol, title: action.onboardingTitle) {
                        RowToggle(isOn: model.isOn(action)) { model.set(action, $0) }
                    }
                }
            }
        }
    }
}

private struct AppGroup: View {
    let model: OnboardingModel

    var body: some View {
        OnboardingGroup(title: "App") {
            OnboardingRow(symbol: "power", title: "Open at login") {
                RowToggle(isOn: model.launchAtLogin) { model.setLaunchAtLogin($0) }
            }
            OnboardingRow(symbol: "dock.rectangle", title: "Hide Dock icon") {
                RowToggle(isOn: model.hideDockIcon) { model.setHideDockIcon($0) }
            }
            OnboardingRow(symbol: "point.3.connected.trianglepath.dotted", title: "MCP server for agents") {
                RowToggle(isOn: model.agentServer) { model.setAgentServer($0) }
            }
            .help("Let Claude Code, Codex and other MCP clients edit and export your recordings. Everything stays on this Mac.")
        }
    }
}

// MARK: - Done

private struct SummaryGroup: View {
    let model: OnboardingModel

    var body: some View {
        let routes = OnboardingModel.routeOrder.filter { model.isOn($0) }
        OnboardingGroup {
            ForEach([Pass.screen, .microphone, .camera]) { pass in
                OnboardingRow(symbol: pass.icon, title: pass.name) {
                    Text(model.passes.ok(pass) ? "On" : "Off")
                        .font(.system(size: 12))
                        .foregroundStyle(Palette.secondaryLabel)
                }
            }
            OnboardingRow(symbol: "keyboard", title: "Shortcuts") {
                Text("\(model.tried.count) of \(OnboardingModel.shortcutOrder.count) tried")
                    .font(.system(size: 12))
                    .foregroundStyle(Palette.secondaryLabel)
                    .monospacedDigit()
            }
            OnboardingRow(symbol: "arrow.triangle.branch", title: "After a capture") {
                Text(routes.isEmpty ? "Nothing" : routes.map(\.onboardingShortTitle).joined(separator: ", "))
                    .font(.system(size: 12))
                    .foregroundStyle(Palette.secondaryLabel)
                    .lineLimit(1)
            }
        }
    }
}

private extension AfterCaptureAction {
    var onboardingShortTitle: String {
        switch self {
        case .showOverlay: "Card"
        case .copy: "Copy"
        case .save: "Save"
        case .annotate: "Edit"
        case .pin: "Pin"
        case .upload: "Upload"
        case .openVideoEditor: "Studio"
        }
    }
}
