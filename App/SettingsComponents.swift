//
//  SettingsComponents.swift
//  Gibbon
//
//  The pieces every Settings pane is made of. Panes stay native grouped
//  forms - that is what a Mac settings window should feel like - but their
//  buttons, shortcuts and status marks come from the app's own glass set so
//  Settings reads as the same product as the editors.
//

import AppKit
import AVFoundation
import SwiftUI

// MARK: - Page

/// The scaffold for one pane: a grouped form with the standard insets and
/// the system's own switches, so Settings reads like the rest of the Mac.
struct SettingsPage<Content: View>: View {
    @ViewBuilder var content: () -> Content

    var body: some View {
        Form { content() }
            .formStyle(.grouped)
            .scrollContentBackground(.hidden)
            .contentMargins(.top, 8, for: .scrollContent)
            // A Form's toggles are checkboxes on macOS unless told otherwise.
            .toggleStyle(.switch)
    }
}

/// The same label rhythm across settings panes, with descriptions allowed to
/// wrap at the window's minimum width instead of being vertically truncated.
struct SettingsControlLabel: View {
    let title: String
    let detail: String

    init(_ title: String, detail: String) {
        self.title = title
        self.detail = detail
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
            Text(detail)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .fixedSize(horizontal: false, vertical: true)
    }
}

/// A form row with its label on the left and a control on the right,
/// centered on the row's height. `LabeledContent` in a grouped form lines
/// the control up with the label's first baseline instead, so a field or
/// button rides high, and sits on the top line of a two-line label.
struct SettingsRow<Label: View, Content: View>: View {
    @ViewBuilder var content: () -> Content
    @ViewBuilder var label: () -> Label

    var body: some View {
        HStack(alignment: .center, spacing: Space.l) {
            label()
                .frame(maxWidth: .infinity, alignment: .leading)
            content()
        }
    }
}

extension SettingsRow where Label == Text {
    init(_ title: String, @ViewBuilder content: @escaping () -> Content) {
        self.content = content
        self.label = { Text(title) }
    }
}

/// A compact glass button for actions inside a form row.
struct SettingsButton: View {
    let title: String
    var systemImage: String? = nil
    var isProminent = false
    var avatar: Image? = nil
    let action: () -> Void

    init(_ title: String, systemImage: String? = nil, avatar: Image? = nil, isProminent: Bool = false, action: @escaping () -> Void) {
        self.title = title
        self.systemImage = systemImage
        self.avatar = avatar
        self.isProminent = isProminent
        self.action = action
    }

    var body: some View {
        GlassCapsuleButton(
            title: title,
            systemImage: systemImage,
            height: GlassMetrics.compactHeight,
            isProminent: isProminent,
            avatar: avatar,
            action: action
        )
        .fixedSize()
    }
}

// MARK: - Permissions

struct SettingsPassRow: View {
    let pass: Pass
    let passes: Passes

    var body: some View {
        let state = passes.state(pass), says = passes.advice(pass)
        HStack(spacing: 12) {
            Image(systemName: pass.icon)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(state == .ok ? Palette.label : (pass.needed ? Palette.warning : Palette.secondaryLabel))
                .frame(width: 22)

            SettingsControlLabel(pass.name, detail: state == .ok || state == .ask ? pass.why : says.text)

            Spacer(minLength: 8)

            if state == .ok {
                Label("Allowed", systemImage: "checkmark").font(.callout).foregroundStyle(.secondary)
            } else if let button = says.button {
                SettingsButton(button, isProminent: pass.needed) { passes.fix(pass) }
            }
        }
        .motion(value: state)
    }
}

/// Always-visible readiness summary at the bottom of the Settings sidebar:
/// whether Gibbon can capture right now, and how to start.
struct SettingsStatusFooter: View {
    let passes: Passes

    var body: some View {
        let missing: Pass? = passes.ok(.screen) ? nil : .screen
        HStack(alignment: .center, spacing: 9) {
            StatusDot(color: missing == nil ? Palette.success : Palette.warning)

            VStack(alignment: .leading, spacing: 1) {
                Text(missing == nil ? "Ready to capture" : "Needs attention")
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundStyle(Palette.label)
                Text(missing.map { passes.advice($0).title } ?? SettingsStatusFooter.versionString)
                    .font(.system(size: 10.5))
                    .foregroundStyle(Palette.secondaryLabel)
                    .lineLimit(1)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 14)
        .contentShape(Rectangle())
        .onTapGesture {
            if let missing { OnboardingWindowController.fix(missing) }
        }
        .motion(value: missing)
    }

    static let versionString: String = {
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "0.0"
        let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "0"
        return "Version \(version) (\(build))"
    }()
}
