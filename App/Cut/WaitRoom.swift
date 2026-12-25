//  WaitRoom.swift
//  The waiting screen's picture: the clay gibbon at his cutting desk, drawn live by Film/wait.js. He does whatever Gibbon is really doing.
//  The page has no internet and sees nothing but the small drafts already on screen. If it can't start, GibbonWait stays.

import SwiftUI
import WebKit

/// What he is busy with. The names are the acts in Film/wait.js.
nonisolated enum WaitAct: String, CaseIterable {
    case listen, think, draw, cut, print
    /// From the line under the title, so the picture and the words always agree.
    static func of(_ text: String, chat: Bool = false) -> WaitAct {
        if chat { return .think }
        let has = { (words: [String]) in words.contains { text.localizedCaseInsensitiveContains($0) } }
        if has(["every frame"]) { return .print }
        if has(["Getting ready", "Listening"]) { return .listen }
        if has(["new scene", "pictures and clips"]) { return .draw }
        if has(["Fixing", "Putting it together", "sharp one", "Marking"]) { return .cut }
        return .think
    }
}

struct WaitRoom: View {
    var act: WaitAct, value: Double?, drafts: [Cutter.Draft], spot: CGRect
    @Binding var live: Bool

    var body: some View {
        ZStack {
            if !live { GibbonWait(spot: spot) }
            Room(act: act, value: value, drafts: drafts, spot: spot, live: $live).opacity(live ? 1 : 0)
        }
        .animation(.easeOut(duration: 0.5), value: live)
    }

    private struct Room: NSViewRepresentable {
        var act: WaitAct, value: Double?, drafts: [Cutter.Draft], spot: CGRect
        @Binding var live: Bool
        @Environment(\.accessibilityReduceMotion) private var still
        @Environment(\.colorScheme) private var scheme

        func makeCoordinator() -> WaitPage { WaitPage.take() }
        func makeNSView(context: Context) -> WKWebView {
            context.coordinator.changed = { on in live = on }
            let web = context.coordinator.open()
            // Opened ahead of time: tell the window once it is done building itself.
            if context.coordinator.ready { Task { context.coordinator.changed(context.coordinator.ready) } }
            return web
        }
        func updateNSView(_ web: WKWebView, context: Context) {
            context.coordinator.show(act: act, value: value, drafts: drafts, spot: spot, night: scheme == .dark, still: still)
        }
        static func dismantleNSView(_ web: WKWebView, coordinator: WaitPage) { coordinator.close() }
    }
}

@MainActor
final class WaitPage: NSObject, WKURLSchemeHandler, WKNavigationDelegate, WKScriptMessageHandler {
    var changed: (Bool) -> Void = { _ in }
    private(set) var web: WKWebView?
    private(set) var ready = false
    private var last: [String: Any] = [:], hung = Set<String>()
    private var wanted: (() -> Void)?

    /// Only these leave the app's folder.
    private static let files = ["wait.html": "text/html", "wait.js": "text/javascript", "engine.js": "text/javascript", "sculpt.js": "text/javascript", "three.js": "text/javascript"]

    /// The first time ever, the Mac needs a few seconds to build the shaders. So it starts while the person is still choosing.
    private static var spare: WaitPage?
    static func getReady() { if spare == nil { spare = WaitPage(); _ = spare?.open() } }
    static func take() -> WaitPage { defer { spare = nil }; return spare ?? WaitPage() }
    static func putAway() { take().close() }

    /// `cold` is for timing: a number no shader has seen, so nothing comes from the Mac's cache.
    func open(cold: Int? = nil) -> WKWebView {
        if let web { return web }
        let setup = WKWebViewConfiguration()
        setup.setURLSchemeHandler(self, forURLScheme: "wait")
        setup.websiteDataStore = .nonPersistent()
        // Out of sight, macOS runs a page on its slowest lane. Setting up then took a minute and a half, not four seconds.
        setup.preferences.inactiveSchedulingPolicy = .none
        setup.userContentController.add(Ear(self), name: "ready")
        let web = WKWebView(frame: CGRect(x: 0, y: 0, width: 640, height: 480), configuration: setup)
        web.navigationDelegate = self
        web.underPageBackgroundColor = .clear
        web.load(URLRequest(url: URL(string: "wait://film/wait.html" + (cold.map { "?cold=\($0)" } ?? ""))!))
        self.web = web
        return web
    }
    func close() {
        changed = { _ in }
        web?.stopLoading()
        web?.configuration.userContentController.removeAllScriptMessageHandlers()
        web?.loadHTMLString("", baseURL: nil)
        web = nil
        ready = false
    }

    func show(act: WaitAct, value: Double?, drafts: [Cutter.Draft], spot: CGRect, night: Bool, still: Bool) {
        let send = { [weak self] in
            guard let self, let web = self.web else { return }
            var now: [String: Any] = ["act": act.rawValue, "value": value.map { ($0 * 200).rounded() / 200 } ?? NSNull(), "night": night, "still": still]
            now["spot"] = [spot.minX, spot.minY, spot.width, spot.height].map { Double($0.rounded()) }
            // Only what changed. The page keeps the rest.
            var news = now.filter { key, new in !(self.last[key].map { ($0 as AnyObject).isEqual(new) } ?? false) }
            self.last = now
            let fresh = drafts.filter { !self.hung.contains($0.id) }
            if !fresh.isEmpty {
                fresh.forEach { self.hung.insert($0.id) }
                news["drafts"] = fresh.compactMap { draft in Self.jpeg(draft.picture).map { [draft.id, "data:image/jpeg;base64," + $0.base64EncodedString()] } }
            }
            guard !news.isEmpty else { return }
            web.callAsyncJavaScript("return await WAIT.set(news)", arguments: ["news": news], in: nil, in: .page)
        }
        if ready { send() } else { wanted = send }
    }
    private static func jpeg(_ picture: CGImage) -> Data? { NSBitmapImageRep(cgImage: picture).representation(using: .jpeg, properties: [.compressionFactor: 0.8]) }

    func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage) {
        guard web != nil, !ready else { return }
        ready = true
        wanted?()
        wanted = nil
        changed(true)
    }
    /// The page died, or never came: the old gibbon takes over.
    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
        ready = false
        changed(false)
    }
    func webView(_ webView: WKWebView, decidePolicyFor action: WKNavigationAction) async -> WKNavigationActionPolicy {
        ["wait", "about"].contains(action.request.url?.scheme) ? .allow : .cancel
    }

    func webView(_ webView: WKWebView, start task: any WKURLSchemeTask) {
        let name = task.request.url?.lastPathComponent ?? ""
        guard let url = task.request.url, let type = Self.files[name], let folder = Bundle.main.resourceURL,
            let data = try? Data(contentsOf: folder.appendingPathComponent("Film/\(name)"), options: .mappedIfSafe),
            let answer = HTTPURLResponse(url: url, statusCode: 200, httpVersion: nil, headerFields: ["Content-Type": type + "; charset=utf-8", "Content-Length": "\(data.count)"])
        else { return task.didFailWithError(URLError(.fileDoesNotExist)) }
        task.didReceive(answer)
        task.didReceive(data)
        task.didFinish()
    }
    func webView(_ webView: WKWebView, stop task: any WKURLSchemeTask) {}

    /// WebKit holds on to whoever listens, so it gets a small stand-in.
    private final class Ear: NSObject, WKScriptMessageHandler {
        weak var owner: WaitPage?
        init(_ owner: WaitPage) { self.owner = owner }
        func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage) { owner?.userContentController(controller, didReceive: message) }
    }
}

#if DEBUG
    extension WaitPage {
        /// Turns the scene by hand for two seconds, because a window nobody can see gets no turns from WebKit.
        /// ms: one picture. moves: the most any two neighbours differ, in shades of 255 on average. wall: the most an empty bit of wall ever changes.
        static let pace = """
            const c = document.querySelector('canvas'), S = Object.assign(document.createElement('canvas'), { width: 160, height: 100 }).getContext('2d', { willReadFrequently: true });
            const look = () => { S.drawImage(c, 0, 0, 160, 100); return S.getImageData(0, 0, 160, 100).data; }; let ms = 5e6, last = null, moves = 0, wall = 0, first = null;
            const gl = c.getContext('webgl2'), px = new Uint8Array(4), turn = () => { WAIT.tick(ms += 1000 / 60); gl.readPixels(0, 0, 1, 1, gl.RGBA, gl.UNSIGNED_BYTE, px); };
            for (let i = 0; i < 90; i++) turn();
            const a = performance.now(); for (let i = 0; i < 60; i++) turn(); const cost = (performance.now() - a) / 60;
            for (let i = 0; i < 120; i++) { WAIT.tick(ms += 1000 / 60); const p = look().slice(); if (last) { let d = 0; for (let q = 0; q < p.length; q++) d += Math.abs(p[q] - last[q]); moves = Math.max(moves, d / p.length); }
              first ??= p; for (let y = 36; y < 44; y++) for (let x = 140; x < 152; x++) wall = Math.max(wall, Math.abs(p[(y * 160 + x) * 4] - first[(y * 160 + x) * 4])); last = p; }
            return JSON.stringify({ ms: +cost.toFixed(2), moves: +moves.toFixed(3), wall });
            """
    }
#endif

/// A film reel turning, for the short waits. Twelve small pictures from the same scene, so it costs nothing.
struct ReelSpin: View {
    var size: CGFloat = 18
    @Environment(\.accessibilityReduceMotion) private var still
    static let turns: [CGImage] = {
        guard let url = Bundle.main.url(forResource: "reel", withExtension: "png", subdirectory: "Mascot"), let source = CGImageSourceCreateWithURL(url as CFURL, nil),
            let strip = CGImageSourceCreateImageAtIndex(source, 0, nil)
        else { return [] }
        return (0..<12).compactMap { strip.cropping(to: CGRect(x: $0 * strip.height, y: 0, width: strip.height, height: strip.height)) }
    }()
    var body: some View {
        if Self.turns.count == 12 {
            TimelineView(.animation(minimumInterval: 1 / 24, paused: still)) { now in
                Image(decorative: Self.turns[Int(now.date.timeIntervalSinceReferenceDate * 20) % 12], scale: 1).resizable().interpolation(.high)
            }
            .frame(width: size, height: size).accessibilityElement().accessibilityLabel("Working")
        } else { ProgressView().controlSize(.small) }
    }
}
