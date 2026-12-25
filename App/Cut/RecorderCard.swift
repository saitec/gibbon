//  RecorderCard.swift
//  The one thing you see when you record: yourself, the microphone, what to record, and a big red button.
//  While it records, the same card is the controls. RecordingBarPresenter owns the panel it lives in.

import AVFoundation
import Combine
import SwiftUI

/// What the red button records.
enum RecorderSource: String, CaseIterable {
    case screen, window, area, me
    var name: String { ["screen": "Screen", "window": "Window", "area": "Area", "me": "Just me"][rawValue]! }
    var icon: String { ["screen": "macbook", "window": "macwindow", "area": "rectangle.dashed", "me": "person.fill"][rawValue]! }
    var press: String { ["screen": "Record the screen", "window": "Pick a window", "area": "Draw an area", "me": "Record me"][rawValue]! }
}

/// How the card looks when nothing real is behind it, for pictures of the window.
struct RecorderPose {
    enum State { case ready, waking, recording, paused }
    var state = State.ready, face: NSImage?, source = RecorderSource.screen, pass = ScreenPass.Step.fine, off: Set<Pass> = []
}

struct RecorderCard: View {
    static let width: CGFloat = 320, picture: CGFloat = 200, tallest: CGFloat = 500
    var pose: RecorderPose?
    @State private var bar = RecordingBarPresenter.shared
    var body: some View {
        Group { if pose.map({ $0.state == .ready }) ?? (bar.mode == .picker) { Ready(pose: pose) } else { Running(pose: pose) } }
            .frame(width: Self.width)
    }
}

/// The Mac's own colours. A panel that never takes the keyboard dims `.primary`, so these are asked for by name.
private let words = Color(nsColor: .labelColor), soft = Color(nsColor: .secondaryLabelColor), wash = Color(nsColor: .labelColor).opacity(0.08)

// MARK: - Before

private struct Ready: View {
    let pose: RecorderPose?
    @State private var bar = RecordingBarPresenter.shared
    @State private var count = CaptureCountdownPresenter.shared
    @State private var target = RecordingSourceTargetPresenter.shared
    @State private var area = RecordingAreaSelectionPresenter.shared
    @State private var pass = ScreenPass.shared
    @State private var passes = Passes.shared
    @State private var cameras: [AVCaptureDevice] = []
    @State private var microphones: [AVCaptureDevice] = []
    /// What macOS would pick, for when nothing is chosen or the chosen one is unplugged.
    @State private var usual: (camera: AVCaptureDevice?, mic: AVCaptureDevice?)
    @AppStorage("recorderSource") private var source = RecorderSource.screen
    @AppStorage(GibbonPreferences.recordingCameraDeviceIDKey) private var cameraID = ""
    @AppStorage(GibbonPreferences.recordingMicrophoneDeviceIDKey) private var microphoneID = ""
    @AppStorage(GibbonPreferences.recordingSystemAudioKey) private var computer = false
    @AppStorage(GibbonPreferences.recordingStartDelaySecondsKey) private var delay = 3

    private var chosen: RecorderSource { pose?.source ?? source }
    /// Everything but `Just me` needs the Mac's OK to see the screen.
    private var step: ScreenPass.Step { chosen == .me ? .fine : pose?.pass ?? pass.step }
    private var pointing: Bool { target.isActive || area.isActive }
    /// `Just me` needs a camera, so it always shows one.
    private var camera: AVCaptureDevice? {
        cameras.first { $0.uniqueID == cameraID } ?? (cameraID.isEmpty && source != .me ? nil : usual.camera ?? cameras.first)
    }
    private var mic: AVCaptureDevice? { microphoneID.isEmpty ? nil : microphones.first { $0.uniqueID == microphoneID } ?? usual.mic }

    var body: some View {
        VStack(spacing: 0) {
            Face(pose: pose, on: camera != nil && !off(.camera)).overlay(alignment: .top) { corners }
            VStack(spacing: 14) {
                if step != .fine { needsPass } else { VStack(spacing: 2) {
                    if off(.camera) { blocked(.camera, "video.slash.fill", "Camera is off") } else { Menu { cameraList } label: { row("video.fill", "video.slash.fill", pose == nil ? camera?.localizedName : "FaceTime HD Camera", "No camera") } }
                    if off(.microphone) { blocked(.microphone, "mic.slash.fill", "Microphone is off") } else { Menu { microphoneList } label: {
                        row("mic.fill", "mic.slash.fill", pose == nil ? mic?.localizedName : "MacBook Pro Microphone", "No microphone") {
                            if pose != nil || !microphoneID.isEmpty { Level(pose: pose) }
                        }
                    } }
                }
                .menuStyle(.button).buttonStyle(.plain).menuIndicator(.hidden) }
                HStack(spacing: 6) {
                    ForEach(RecorderSource.allCases, id: \.self) { one in
                        Button { pick(one) } label: {
                            VStack(spacing: 5) {
                                Image(systemName: one.icon).font(.system(size: 20, weight: .medium)).frame(height: 24)
                                Text(one.name).font(.system(size: 12, weight: .medium))
                            }
                            .foregroundStyle(chosen == one ? words : soft).frame(maxWidth: .infinity).frame(height: 62)
                            .background(chosen == one ? wash.opacity(1.8) : .clear, in: .rect(cornerRadius: 16)).contentShape(.rect)
                        }
                        .buttonStyle(Dip()).accessibilityAddTraits(chosen == one ? .isSelected : [])
                    }
                }
                Button(action: go) {
                    HStack(spacing: 10) {
                        Image(systemName: count.isRunning || pointing ? "xmark" : button.icon)
                        Text(count.isRunning || pointing ? "Not yet" : button.press)
                    }
                    .font(.system(size: 19, weight: .bold)).foregroundStyle(.white).frame(maxWidth: .infinity).frame(height: 58)
                    .background(Color(nsColor: count.isRunning || pointing ? .systemGray : step == .fine ? .systemRed : .controlAccentColor), in: .rect(cornerRadius: 20)).contentShape(.rect)
                }
                .buttonStyle(Dip())
            }
            .padding(14)
        }
        .task {
            guard pose == nil else { return }
            await look()
            if UserDefaults.standard.object(forKey: GibbonPreferences.recordingMicrophoneDeviceIDKey) == nil, let mic = usual.mic { microphoneID = mic.uniqueID }
        }
        .onReceive(NotificationCenter.default.publisher(for: AVCaptureDevice.wasConnectedNotification).receive(on: RunLoop.main)) { _ in Task { await look() } }
        .onReceive(NotificationCenter.default.publisher(for: AVCaptureDevice.wasDisconnectedNotification).receive(on: RunLoop.main)) { _ in Task { await look() } }
        .task(id: bar.shown) {
            // macOS doesn't say when a switch is flipped, so the card looks while it is open.
            while pose == nil, bar.shown, !Task.isCancelled {
                await passes.look()
                try? await Task.sleep(for: .seconds(1.5))
            }
        }
        .onChange(of: off(.camera)) { _, _ in warm() }
        .onChange(of: camera?.uniqueID) { _, _ in warm() }
        .onChange(of: bar.shown) { _, _ in warm() }
        .onChange(of: microphoneID) { _, _ in if pose == nil, bar.shown { Ear.shared.listen() } }
    }

    private var button: (icon: String, press: String) {
        switch step {
        case .fine: ("record.circle.fill", chosen.press)
        case .ask: ("eye.fill", "Allow the screen")
        case .turnOn: ("switch.2", "Open the list")
        case .reopen: ("arrow.clockwise", "Reopen Gibbon")
        }
    }
    /// Sits where the camera and microphone were, at the same height, so nothing jumps.
    private var needsPass: some View {
        let say: (String, String) = switch step {
        case .reopen: ("You're in", "macOS wants Gibbon to restart once. You'll come back right here.")
        case .turnOn: ("Switch Gibbon on", "It's in the Screen Recording list. This card notices when you're done.")
        default: ("Gibbon can't see your screen yet", "Your Mac wants your OK first. You only do this once.")
        }
        return HStack(spacing: 14) {
            Image(systemName: step == .reopen ? "checkmark.circle.fill" : "eye.slash.fill").font(.system(size: 24, weight: .medium)).foregroundStyle(step == .reopen ? Color(nsColor: .systemGreen) : soft).frame(width: 32)
            VStack(alignment: .leading, spacing: 3) {
                Text(say.0).font(.system(size: 15, weight: .semibold)).foregroundStyle(words)
                Text(say.1).font(.system(size: 13)).foregroundStyle(soft).fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 14).frame(height: 90).background(wash, in: .rect(cornerRadius: 14)).accessibilityElement(children: .combine)
    }

    /// Said no to, or locked. Not asked yet is fine: macOS asks when it's picked.
    private func off(_ one: Pass) -> Bool { pose.map { $0.off.contains(one) } ?? [.off, .stuck, .locked].contains(passes.state(one)) }
    /// Takes the place of the menu, because picking a camera macOS keeps away does nothing.
    private func blocked(_ one: Pass, _ icon: String, _ text: String) -> some View {
        Button { OnboardingWindowController.fix(one) } label: {
            HStack(spacing: 12) {
                Image(systemName: icon).font(.system(size: 16, weight: .medium)).foregroundStyle(Color(nsColor: .systemOrange)).frame(width: 24)
                Text(text).font(.system(size: 15, weight: .medium)).lineLimit(1)
                Spacer(minLength: 6)
                Text("Fix it").font(.system(size: 13, weight: .semibold))
                Image(systemName: "chevron.right").font(.system(size: 11, weight: .bold)).foregroundStyle(soft)
            }
            .foregroundStyle(words).padding(.horizontal, 12).frame(height: 44).background(wash, in: .rect(cornerRadius: 14)).contentShape(.rect)
        }
    }

    /// macOS can take a second to list its cameras, so the card doesn't wait for it.
    private func look() async {
        guard pose == nil else { return }
        let seen = await Plugged.look()
        (cameras, microphones) = (seen.cameras, seen.microphones)
        usual = (seen.camera, seen.microphone)
        warm()
    }
    private func warm() {
        guard pose == nil, bar.shown, bar.mode == .picker else { return }
        let id = off(.camera) ? nil : camera?.uniqueID
        Task {
            if let id { await CameraRecordingManager.shared.startPreview(deviceID: id, displayID: nil, floating: false) } else {
                await CameraRecordingManager.shared.stopPreview()
            }
        }
    }
    private func pick(_ one: RecorderSource) {
        guard !count.isRunning else { return }
        target.cancel()
        area.cancel()
        source = one
    }

    private func go() {
        if count.isRunning { return count.cancel() }
        if pointing {
            target.cancel()
            return area.cancel()
        }
        if source != .me, !pass.look() { return pass.next() }
        bar.closeTeleprompter()
        switch source {
        case .screen: NSScreen.screens.count > 1 ? target.begin(.display) : OneKey.countedScreen()
        case .window: target.begin(.window)
        case .area: area.begin()
        case .me:
            Task {
                guard await count.runIfNeeded(seconds: delay, displayID: nil, notch: true) else { return }
                OneKey.camera()
            }
        }
    }

    private var corners: some View {
        HStack {
            Button { bar.close() } label: { Image(systemName: "xmark").modifier(Corner()) }.buttonStyle(Dip()).accessibilityLabel("Close")
            Spacer()
            Menu {
                Picker("Count in", selection: $delay) {
                    Text("Straight away").tag(0)
                    Text("3 seconds").tag(3)
                    Text("5 seconds").tag(5)
                }
                Toggle("Record the Mac's sound", isOn: $computer)
                Button("Write a script") { bar.toggleTeleprompter() }
                Divider()
                Button("Settings") { SettingsWindowController.show(tab: .general) }
            } label: {
                Image(systemName: "ellipsis").modifier(Corner())
            }
            .menuStyle(.button).buttonStyle(.plain).menuIndicator(.hidden).fixedSize().accessibilityLabel("More")
        }
        .padding(18)
    }

    private func row(_ on: String, _ off: String, _ name: String?, _ none: String, @ViewBuilder more: () -> some View = { EmptyView() }) -> some View {
        HStack(spacing: 12) {
            Image(systemName: name == nil ? off : on).font(.system(size: 16, weight: .medium)).frame(width: 24)
            Text(name ?? none).font(.system(size: 15, weight: .medium)).lineLimit(1)
            Spacer(minLength: 6)
            more()
            Image(systemName: "chevron.down").font(.system(size: 11, weight: .bold)).foregroundStyle(soft)
        }
        .foregroundStyle(name == nil ? soft : words).padding(.horizontal, 12).frame(height: 44).background(wash, in: .rect(cornerRadius: 14)).contentShape(.rect)
    }
    @ViewBuilder private var cameraList: some View {
        ForEach(cameras, id: \.uniqueID) { device in
            Toggle(device.localizedName, isOn: Binding(get: { camera?.uniqueID == device.uniqueID }, set: { _ in allow(.camera) { cameraID = device.uniqueID } }))
        }
        Divider()
        Button("No camera") {
            cameraID = ""
            if source == .me { source = .screen }
        }
    }
    @ViewBuilder private var microphoneList: some View {
        let now = mic?.uniqueID
        ForEach(microphones, id: \.uniqueID) { device in
            Toggle(device.localizedName, isOn: Binding(get: { now == device.uniqueID }, set: { _ in allow(.microphone) { microphoneID = device.uniqueID } }))
        }
        Divider()
        Button("No microphone") { microphoneID = "" }
    }
    private func allow(_ kind: RecordingInputAuthorization.Input, _ then: @escaping () -> Void) {
        Task { if await RecordingInputAuthorization.ensureAccess(for: kind) { then() } }
    }
}

// MARK: - While it runs

/// The recording that runs now, screen or camera, for the card and the notch alike.
@MainActor struct RecorderNow {
    var pose: RecorderPose?
    private var screen: ScreenRecordingManager { .shared }
    private var take: CameraTake { .shared }

    var me: Bool { pose.map { $0.source == .me } ?? take.isRunning }
    var paused: Bool { pose.map { $0.state == .paused } ?? (me ? take.paused : screen.state == .paused) }
    /// Starting and saving are moments when nothing can be pressed safely.
    var busy: String? {
        if let pose { return pose.state == .waking ? "Waking the camera" : nil }
        if me { return take.stage == .opening ? "Waking the camera" : take.stage == .saving ? "Saving it" : nil }
        return screen.state == .starting ? "Getting ready" : screen.state == .finishing ? "Saving it" : nil
    }
    var waking: Bool { me && (pose?.state == .waking || take.stage == .opening) }
    var time: Double { pose != nil ? 74 : me ? take.elapsed : screen.elapsedTime }
    func toss() { me ? take.confirm(again: false) : screen.confirmDeleteRecording() }
    func again() { me ? take.confirm(again: true) : screen.confirmRestartRecording() }
    func stop() { me ? take.stop() : screen.stopRecording() }
    func pause() { if me { take.pause(!paused) } else { paused ? screen.resumeRecording() : screen.pauseRecording() } }
}

private struct Running: View {
    let pose: RecorderPose?
    private var now: RecorderNow { RecorderNow(pose: pose) }
    private var me: Bool { now.me }
    private var paused: Bool { now.paused }
    private var busy: String? { now.busy }
    private var waking: Bool { now.waking }

    var body: some View {
        VStack(spacing: 0) {
            if me { Face(pose: pose, on: true) }
            VStack(spacing: 14) {
                HStack(spacing: 9) {
                    if let busy {
                        ReelSpin(size: 20)
                        Text(busy).font(.system(size: 17, weight: .semibold))
                    } else {
                        Circle().fill(Color(nsColor: paused ? .systemGray : .systemRed)).frame(width: 10, height: 10)
                        TimelineView(.periodic(from: .now, by: 0.5)) { _ in Text(clock(now.time)).font(.system(size: 24, weight: .bold)).monospacedDigit() }
                        if paused { Text("Paused").font(.system(size: 15, weight: .medium)).foregroundStyle(soft) }
                    }
                    Spacer()
                    Level(pose: pose).padding(.trailing, 6)
                    Button { now.toss() } label: {
                        Image(systemName: "trash.fill").font(.system(size: 13, weight: .semibold)).frame(width: 32, height: 32).background(wash, in: .circle).contentShape(.circle)
                    }
                    .buttonStyle(Dip()).disabled(busy != nil).opacity(busy == nil ? 1 : 0.4).help("Throw it away").accessibilityLabel("Throw it away")
                }
                .foregroundStyle(words).frame(height: 32).padding(.horizontal, 4)
                HStack(spacing: 0) {
                    small("Start over", "arrow.counterclockwise") { now.again() }
                    Button { now.stop() } label: {
                        RoundedRectangle(cornerRadius: 7).fill(.white).frame(width: 24, height: 24).frame(width: 72, height: 72)
                            .background(Color(nsColor: .systemRed), in: .circle).contentShape(.circle)
                    }
                    .buttonStyle(Dip()).accessibilityLabel("Stop").padding(.horizontal, 6)
                    // A camera that is still waking can be called off. Saving cannot.
                    .disabled(busy != nil && !waking).opacity(busy != nil && !waking ? 0.4 : 1)
                    small(paused ? "Go on" : "Pause", paused ? "play.fill" : "pause.fill") {
                        now.pause()
                    }
                }
            }
            .padding(14)
        }
    }
    private func small(_ name: String, _ icon: String, act: @escaping () -> Void) -> some View {
        Button(action: act) {
            VStack(spacing: 6) {
                Image(systemName: icon).font(.system(size: 17, weight: .semibold)).frame(width: 52, height: 52).background(wash, in: .circle)
                Text(name).font(.system(size: 11, weight: .medium)).foregroundStyle(soft).lineLimit(1).fixedSize()
            }
            .foregroundStyle(words).frame(maxWidth: .infinity).contentShape(.rect)
        }
        .buttonStyle(Dip()).disabled(busy != nil).opacity(busy == nil ? 1 : 0.4)
    }
}

// MARK: - Pieces

/// The live picture, or the gibbon when no camera is on.
private struct Face: View {
    let pose: RecorderPose?, on: Bool
    var body: some View {
        ZStack {
            if let face = pose?.face { Color.black.overlay { Image(nsImage: face).resizable().scaledToFill() } } else if on {
                Color.black
                ReelSpin(size: 30)
                if pose == nil { Mirror() }
            } else {
                wash
                GibbonDisc(pose: "sit", size: 120)
            }
        }
        .frame(width: RecorderCard.width - 16, height: RecorderCard.picture).clipShape(.rect(cornerRadius: 22)).padding([.top, .horizontal], 8)
        .accessibilityHidden(true)
    }
}

/// Shows whichever camera is open now: the warm one before, or the one that is recording.
struct Mirror: View {
    @State private var take = CameraTake.shared
    @State private var warm = CameraRecordingManager.shared
    @State private var notch = Notch.shared
    /// The picture lives in one place. While the notch records, that's the notch.
    var upstairs = false
    var body: some View { if upstairs == (notch.moment == .live), let layer = take.mirror ?? warm.mirror { MirrorView(mirror: layer).id(ObjectIdentifier(layer)) } }
}
private struct MirrorView: NSViewRepresentable {
    let mirror: CALayer
    final class Room: NSView {
        var mirror: CALayer?
        override func layout() {
            super.layout()
            CATransaction.begin()
            CATransaction.setDisableActions(true)
            mirror?.frame = bounds
            for picture in mirror?.sublayers ?? [] {
                picture.bounds = bounds
                picture.position = CGPoint(x: bounds.midX, y: bounds.midY)
            }
            CATransaction.commit()
        }
        /// The card moves when you drag the picture.
        override var mouseDownCanMoveWindow: Bool { true }
    }
    func makeNSView(context: Context) -> Room {
        let room = Room()
        room.wantsLayer = true
        room.mirror = mirror
        room.layer?.addSublayer(mirror)
        return room
    }
    func updateNSView(_ view: Room, context: Context) {}
}

/// What's plugged in. macOS sometimes takes very long to say, or never does. So there's one question at a time, and it waits
/// on a thread of its own: a Swift task that waits holds one of the few the whole app shares.
@MainActor
enum Plugged {
    nonisolated struct Seen: @unchecked Sendable { var cameras: [AVCaptureDevice] = [], microphones: [AVCaptureDevice] = [], camera: AVCaptureDevice?, microphone: AVCaptureDevice? }
    private static var asking: Task<Seen, Never>?
    static var ask: @Sendable () -> Seen = usual
    private(set) static var asked = 0
    nonisolated static let usual: @Sendable () -> Seen = {
        Seen(cameras: RecordingDeviceCatalog.cameras(), microphones: RecordingDeviceCatalog.microphones(), camera: AVCaptureDevice.default(for: .video), microphone: OneKey.usualMicrophone())
    }
    static func look() async -> Seen {
        if let asking { return await asking.value }
        asked += 1
        let ask = ask, task = Task { await withCheckedContinuation { done in Thread.detachNewThread { done.resume(returning: ask()) } } }
        asking = task
        defer { asking = nil }
        return await task.value
    }
}

struct Level: View {
    let pose: RecorderPose?
    @State private var ear = Ear.shared
    var body: some View {
        let loud = pose == nil ? ear.level : 0.6
        HStack(spacing: 3) {
            ForEach(0..<5, id: \.self) { i in
                Capsule().fill(loud > Double(i) / 5 + 0.04 ? Color(nsColor: .systemGreen) : words.opacity(0.18)).frame(width: 4, height: 8 + CGFloat(i) * 2.5)
            }
        }
        .animation(.linear(duration: 0.08), value: loud).accessibilityLabel("Microphone level")
    }
}

private struct Corner: ViewModifier {
    func body(content: Content) -> some View {
        content.font(.system(size: 13, weight: .bold)).foregroundStyle(.white).frame(width: 32, height: 32).background(.black.opacity(0.45), in: .circle).contentShape(.circle)
    }
}
struct Dip: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.scaleEffect(configuration.isPressed ? 0.96 : 1).animation(.easeOut(duration: 0.1), value: configuration.isPressed)
    }
}

// MARK: - The ear

/// How loud the microphone is right now. It only looks at the number. Nothing is kept.
@MainActor @Observable
final class Ear {
    static let shared = Ear()
    private(set) var level = 0.0
    @ObservationIgnored private let drum = Drum()

    func listen() {
        let id = GibbonPreferences.recordingMicrophoneDeviceID
        guard !id.isEmpty, AVCaptureDevice.authorizationStatus(for: .audio) == .authorized else { return rest() }
        drum.heard = { now in Task { @MainActor in Ear.shared.level = max(now, Ear.shared.level * 0.7) } }
        drum.open(id)
    }
    func rest() {
        drum.shut()
        level = 0
    }

    nonisolated static func loudness(_ db: Float) -> Double { min(1, max(0, (Double(db) + 55) / 45)) }

    nonisolated private final class Drum: NSObject, AVCaptureAudioDataOutputSampleBufferDelegate, @unchecked Sendable {
        private let queue = DispatchQueue(label: "ai.sloosh.gibbon.ear")
        private var session: AVCaptureSession?, id = "", last = Date.distantPast
        var heard: (@Sendable (Double) -> Void)?
        func open(_ wanted: String) {
            queue.async { [self] in
                guard let mic = OneKey.microphone(wanted), mic.uniqueID != id else { return }
                stop()
                let new = AVCaptureSession(), output = AVCaptureAudioDataOutput()
                guard let input = try? AVCaptureDeviceInput(device: mic), new.canAddInput(input), new.canAddOutput(output) else { return }
                new.addInput(input)
                new.addOutput(output)
                output.setSampleBufferDelegate(self, queue: queue)
                new.startRunning()
                (session, id) = (new, mic.uniqueID)
            }
        }
        func shut() { queue.async { self.stop() } }
        private func stop() {
            session?.stopRunning()
            (session, id) = (nil, "")
        }
        func captureOutput(_ output: AVCaptureOutput, didOutput sample: CMSampleBuffer, from connection: AVCaptureConnection) {
            guard Date().timeIntervalSince(last) > 0.06, let db = connection.audioChannels.map(\.averagePowerLevel).max() else { return }
            last = Date()
            heard?(Ear.loudness(db))
        }
    }
}
