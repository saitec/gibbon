//
//  GibbonApp.swift
//  Gibbon
//
//  Created by Fayaz Ahmed Aralikatti on 26/04/26.
//

import SwiftUI
import UniformTypeIdentifiers
import UserNotifications
import Carbon

/// `Gibbon --mcp` is the agent relay and must never start the UI, so
/// the choice is made before SwiftUI gets the process.
@main
enum GibbonMain {
    static func main() {
        ScreenPass.answerIfAsked()
        if AgentRelay.isRequested {
            AgentRelay.run()
        }
        signal(SIGPIPE, SIG_IGN)   // An agent that quits mid-answer must not take Gibbon with it.
        // Before anything writes a preference this launch.
        GibbonPreferences.settleOnboardingForExistingInstall()
        GibbonApp.main()
    }
}

struct GibbonApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    @Environment(\.openWindow) var openWindow
    @AppStorage(GibbonPreferences.showMenuBarIconKey) private var showMenuBarIcon = true

    init() {
        // The hand editors open in their quiet layout, without side panes. Settings can still bring the old one back.
        UserDefaults.standard.register(defaults: [GibbonPreferences.usesNewStudioKey: true, GibbonPreferences.usesNewScreenshotEditorKey: true])
    }

    var body: some Scene {
        let _ = configurePreviewPresentation()

        MenuBarExtra(isInserted: $showMenuBarIcon) {
            MenuBarView()
        } label: {
            // Built without an asset catalog, so the template image is loaded by name.
            Image(nsImage: { let icon = NSImage(named: "MenuBarIcon") ?? NSImage(); icon.isTemplate = true; return icon }()).accessibilityLabel("Gibbon")
        }

        Window("Gibbon", id: "CAPTURE_LIBRARY") {
            HomeWindow()
        }
        .windowToolbarStyle(.unified)
        .defaultSize(width: 1240, height: 820)
        .defaultLaunchBehavior(.suppressed)
        .restorationBehavior(.disabled)
        // SwiftUI opens a window scene for every incoming URL or file unless
        // each one opts out. AppDelegate handles both, so without this every
        // `gibbon://` command (Raycast) also opened the Library.
        .handlesExternalEvents(matching: [])
        .commands {
            CommandGroup(after: .newItem) {
                Button("Show Gibbon") { CaptureLibraryModel.shared.show() }
                    .keyboardShortcut("l", modifiers: [.command, .shift])
            }
            CommandGroup(replacing: .help) {
                Button("Welcome to Gibbon") { OnboardingWindowController.show() }
            }
            CommandGroup(replacing: .appSettings) {
                Button("Settings…") { SettingsWindowController.show(tab: .general) }
                    .keyboardShortcut(",", modifiers: .command)
            }
        }
        
        WindowGroup("Gibbon Annotate", id: "ANNOTATION_EDITOR", for: URL.self) { value in
            AnnotationEditorWindow(url: value)
        }
        .windowResizability(.contentMinSize)
        .defaultSize(width: 1100, height: 760)
        .handlesExternalEvents(matching: [])

        WindowGroup("Gibbon Recording Editor", id: "VIDEO_EDITOR", for: URL.self) { value in
            RecordingStudioWindow(url: value)
        }
        .windowResizability(.contentMinSize)
        .defaultSize(width: 1360, height: 860)
        .handlesExternalEvents(matching: [])
        .commands { StudioCommands() }
    }

    @MainActor
    private func configurePreviewPresentation() {
        CaptureLibraryModel.shared.installOpener { [openWindow] in
            openWindow(id: "CAPTURE_LIBRARY")
        }
        CaptureShelfPresenter.shared.onAnnotate = { [openWindow] url in
            openWindow(id: "ANNOTATION_EDITOR", value: url)
        }
        let openVideoEditor: (URL) -> Void = { [openWindow] url in
            let editorURL = ScreenshotHistoryStore.shared.editorURL(for: url)
            openWindow(id: "VIDEO_EDITOR", value: editorURL)
            // Refocusing an existing Studio window does not run its load task
            // again. New windows dismiss their card after a successful load.
            if StudioProjectRegistry.shared.hasLoadedEditor(for: editorURL) {
                CaptureShelf.shared.dismissVideo(for: editorURL)
            }
        }
        CaptureShelfPresenter.shared.onEditVideo = openVideoEditor
        // The menu bar extra has no scene of its own, so it reaches Studio
        // through this opener.
        RecordingProjectOpener.shared.openHandler = openVideoEditor

        CaptureCoordinator.shared.onShowPreview = { [openWindow] url, displayID, source, pointer in
            // Set the editor openers first so auto-annotate can fire during add.
            CaptureShelfPresenter.shared.onAnnotate = { url in
                openWindow(id: "ANNOTATION_EDITOR", value: url)
            }
            CaptureShelfPresenter.shared.onEditVideo = openVideoEditor

            let historyURL = ScreenshotHistoryStore.shared.importScreenshot(from: url, source: source, pointer: pointer)
            CaptureShelf.shared.add(url: historyURL)

            if AfterCaptureActions.isEnabled(.showOverlay, for: .screenshot) {
                CaptureShelfPresenter.shared.show(displayID: displayID)
            }

            return historyURL
        }

        appDelegate.onOpenFiles = { [openWindow] urls in
            for url in urls where UTType(filenameExtension: url.pathExtension)?.conforms(to: .image) == true {
                let historyURL = ScreenshotHistoryStore.shared.importScreenshot(from: url)
                openWindow(id: "ANNOTATION_EDITOR", value: historyURL)
            }
        }

        ScreenRecordingManager.shared.onFinishRecording = { session, displayID in
            Task { @MainActor in
                // A recording session is already an editable project: the
                // screen, camera, audio, and event tracks do not need to be
                // flattened before Studio can open them. Rendering here made
                // Stop behave like Export and blocked short recordings behind
                // a full-resolution transcode.
                let historyURL = await ScreenshotHistoryStore.shared.importRecordingSession(session)
                RecordingProjectStore.shared.reload()
                _ = (historyURL, displayID)
                TinyWindow.shared.show(session)
            }
        }
    }
}

// MARK: - App Delegate

final class AppDelegate: NSObject, NSApplicationDelegate {
    private let updaterManager = UpdaterManager.shared
    private var openedFilesAtLaunch = false

    /// Files handed to us via Finder's "Open With" (or `open -a Gibbon`)
    /// before `onOpenFiles` is wired up, e.g. a cold launch where SwiftUI's
    /// scene body - and therefore the `openWindow` closure - hasn't run yet.
    private var pendingOpenURLs: [URL] = []
    /// `gibbon://` commands queued for the same reason: the preview and
    /// Library openers are installed in the same place as `onOpenFiles`.
    private var pendingCommands: [URL] = []
    var onOpenFiles: (([URL]) -> Void)? {
        didSet {
            guard let onOpenFiles else { return }
            if !pendingOpenURLs.isEmpty {
                let urls = pendingOpenURLs
                pendingOpenURLs = []
                onOpenFiles(urls)
            }
            performPendingCommands()
        }
    }

    /// The notification delegate has to be in place *before* launch
    /// finishes, or the system handles clicks on export notifications
    /// itself - activating the app and never calling us back to reveal the
    /// file. `applicationDidFinishLaunching` is already too late.
    func applicationWillFinishLaunching(_ notification: Notification) {
        UNUserNotificationCenter.current().delegate = RecordingExportNotificationDelegate.shared
        RecordingExportNotifier.registerCategories()
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        if CutCommand.runIfRequested() { return }
        #if DEBUG
        if RecordingExportBenchmark.runIfRequested() { return }
        if RecordingInputSoundsCheck.runIfRequested() { return }
        if ViewportSteadyCheck.runIfRequested() { return }
        if StudioCameraBeautyCheck.runIfRequested() { return }
        #endif
        HotkeyManager.shared.registerHotkeys()
        updaterManager.start()
        AgentServer.shared.updateForPreference()
        RecordingRecoveryCoordinator.recoverInterruptedRecordings()
        // Indexing is background work; let launch settle first.
        DispatchQueue.main.asyncAfter(deadline: .now() + 5) {
            CaptureLibraryIndex.shared.start()
        }
        let launchEvent = NSAppleEventManager.shared().currentAppleEvent
        // A `gibbon://` launch is delivered after this returns. Mark it
        // handled now so the queued Library open below doesn't also run.
        if let launchEvent,
           launchEvent.eventClass == kInternetEventClass,
           launchEvent.eventID == kAEGetURL {
            openedFilesAtLaunch = true
        }
        let launchReason = launchEvent?.paramDescriptor(forKeyword: keyAEPropData)?.enumCodeValue
        let launchedInBackground = launchReason == keyAELaunchedAsLogInItem
            || launchReason == keyAELaunchedAsServiceItem
            || CommandLine.arguments.contains(AgentSocket.launchedByAgentArgument)
        // Let Finder's open-file event reach its editor without also opening a
        // Library. Login/service launches keep the existing quiet menu-bar mode.
        DispatchQueue.main.async { [weak self] in
            guard let self, !launchedInBackground, !self.openedFilesAtLaunch else { return }
            // A fresh install opens on the welcome flow instead.
            guard !OnboardingWindowController.showIfNeeded() else { return }
            if ScreenPass.shared.comeBack() { return RecordingBarPresenter.shared.showPicker() }
            CaptureLibraryModel.shared.show()
        }
    }

    /// Finder "Open With", `open -a Gibbon file.png`, and `gibbon://` commands.
    func application(_ application: NSApplication, open urls: [URL]) {
        // The Dev build registers `gibbon-dev` so it never steals links
        // from an installed release build (see SCREENDROP_URL_SCHEME).
        let commands = urls.filter { ["gibbon", "gibbon-dev"].contains($0.scheme?.lowercased()) }
        let files = urls.filter(\.isFileURL)
        if !commands.isEmpty || !files.isEmpty {
            openedFilesAtLaunch = true
        }
        if !commands.isEmpty {
            pendingCommands.append(contentsOf: commands)
            performPendingCommands()
        }
        guard !files.isEmpty else { return }
        guard let onOpenFiles else {
            pendingOpenURLs.append(contentsOf: files)
            return
        }
        onOpenFiles(files)
    }

    /// Runs once the SwiftUI openers exist. Host is the command:
    /// `gibbon://capture-area`, `gibbon://open-settings?tab=screenshots`.
    private func performPendingCommands() {
        guard onOpenFiles != nil, !pendingCommands.isEmpty else { return }
        let commands = pendingCommands
        pendingCommands = []
        for url in commands {
            switch url.host?.lowercased() {
            case "capture-fullscreen":
                CaptureCoordinator.shared.captureFullscreen()
            case "capture-window":
                CaptureCoordinator.shared.captureWindow()
            case "capture-area":
                CaptureCoordinator.shared.captureArea()
            case "capture-text":
                CaptureCoordinator.shared.captureText()
            case "record-screen":
                // Showing the picker mid-recording would swap out the
                // recording bar, so the same link stops it instead.
                if ScreenRecordingManager.shared.isActive {
                    ScreenRecordingManager.shared.stopRecording()
                } else {
                    RecordingPickerPresenter.shared.show()
                }
            case "record-window":
                RecordingBarPresenter.shared.point(.window)
            case "record-area":
                RecordingBarPresenter.shared.point(.area)
            case "record":
                OneKey.screen()
            case "record-camera":
                OneKey.camera()
            case "stop-recording":
                ScreenRecordingManager.shared.stopRecording()
            case "open-library":
                CaptureLibraryModel.shared.show()
            case "open-settings":
                SettingsWindowController.show(tab: settingsTab(from: url))
            default:
                break
            }
        }
    }

    private func settingsTab(from url: URL) -> SettingsTab? {
        guard let raw = URLComponents(url: url, resolvingAgainstBaseURL: false)?
            .queryItems?
            .first(where: { $0.name == "tab" })?
            .value else { return nil }
        return SettingsTab(rawValue: raw)
    }

    /// Finder, Spotlight and the Dock all reopen the same Library window.
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows: Bool) -> Bool {
        CaptureLibraryModel.shared.show()
        return false
    }

    /// Removes the agent socket so a relay sees the app is gone and
    /// relaunches it, rather than connecting to a dead file.
    func applicationWillTerminate(_ notification: Notification) {
        AgentServer.shared.stop()
    }

    /// Guard against silently losing captures. Screenshots that were never
    /// saved to disk (Auto Save off and not manually saved) only live in the
    /// temporary directory, so quitting - including a Sparkle update relaunch,
    /// which terminates the app - discards them. Warn before that happens.
    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        // Studio's autosave is debounced. Flushing here means quitting never
        // costs the last edit - the project reopens on its draft.
        StudioProjectRegistry.shared.flushDrafts()
        let unsavedProjectCount = StudioProjectRegistry.shared.unsavedProjectCount
        let unsavedCount = CaptureShelf.shared.unsavedItems.count
        if CameraTake.shared.isRunning {
            // No question here: the take is saved first, then Gibbon quits.
            Task { @MainActor in
                _ = await CameraTake.shared.finish()
                sender.reply(toApplicationShouldTerminate: true)
            }
            return .terminateLater
        }
        if ScreenRecordingManager.shared.isActive {
            NSApp.activate(ignoringOtherApps: true)

            let alert = NSAlert()
            alert.alertStyle = .warning
            alert.messageText = "A screen recording is still in progress"
            alert.informativeText = unsavedCount > 0
                ? "Gibbon will finish and save the recording before quitting. You also have \(unsavedCount) unsaved capture\(unsavedCount == 1 ? "" : "s") that will be discarded."
                : "Gibbon will finish and save the recording before quitting. This can take a moment for a long recording."
            alert.addButton(withTitle: "Cancel")
            alert.addButton(withTitle: "Finish Recording and Quit")

            guard alert.runModal() == .alertSecondButtonReturn else {
                return .terminateCancel
            }

            ScreenRecordingManager.shared.finishForTermination { session in
                Task { @MainActor in
                    if let session {
                        _ = await ScreenshotHistoryStore.shared.importRecordingSession(session)
                    }
                    sender.reply(toApplicationShouldTerminate: true)
                }
            }
            return .terminateLater
        }

        guard unsavedCount > 0 else { return .terminateNow }

        NSApp.activate(ignoringOtherApps: true)

        let alert = NSAlert()
        alert.alertStyle = .warning
        alert.messageText = unsavedCount == 1
            ? "You have 1 unsaved capture"
            : "You have \(unsavedCount) unsaved captures"
        var informativeText = """
        These captures haven't been saved to your Mac and will be lost if you quit. \
        Turn on Auto Save in Settings to keep every capture automatically.
        """
        if unsavedProjectCount > 0 {
            // Unlike captures, these are safe - say so, so the warning above
            // doesn't read as covering them too.
            informativeText += """
            \n\n\(unsavedProjectCount) recording project\(unsavedProjectCount == 1 ? " has" : "s have") \
            unsaved edits. Those are kept and restored the next time you open them.
            """
        }
        alert.informativeText = informativeText

        // Cancel is the default (and leftmost-safe) action so an accidental
        // Return never discards work.
        alert.addButton(withTitle: "Cancel")
        alert.addButton(withTitle: "Quit Anyway")

        return alert.runModal() == .alertSecondButtonReturn ? .terminateNow : .terminateCancel
    }
}
