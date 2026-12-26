//  FilmStage.swift
//  Draws a film with the Mac's own WebKit, one exact frame at a time. No browser is shipped with the app.

import AVFoundation
import WebKit

struct FilmLayout {
    struct Voice { let from, to, at: Double }
    struct Event {
        let time: Double
        let kind: String
    }
    struct Scene {
        let kind: String
        let at, length: Double
        let heard: [(word: String, time: Double)]
    }
    let duration: Double, width, height: Int, voice: [Voice], events: [Event], scenes: [Scene], bed, sounds: String, problems: [String], palette: String
    /// Scenes whose code stops, never ends or draws differently each time. These cannot go in a film.
    let broken: Set<Int>
    /// The film as the graphics chip needs it, or nil when only the page can draw it.
    var plan: String? = nil
    func faults(of scene: Int) -> [String] { problems.filter { $0.hasPrefix("Scene \(scene):") }.map { String($0.drop { $0 != ":" }.dropFirst(2)) } }
}

nonisolated struct StuckScene: LocalizedError {
    let scene: Int
    var errorDescription: String? {
        scene < 0 ? "The film took too long to draw. Try again." : "Scene \(scene + 1) took too long to draw. Try again, or pick another look."
    }
}

@MainActor
final class FilmStage: NSObject, WKURLSchemeHandler, WKNavigationDelegate, WKScriptMessageHandler {
    /// Counts pages. Anything still on its way to a page that has closed is dropped.
    private var serial = 0
    private var building = -1, codes: [String] = [], sealed: WKContentRuleList?
    private var web: WKWebView?
    private var window: NSWindow!
    private var stopped = Set<ObjectIdentifier>()
    private let take: Take
    private var generators: [String: AVAssetImageGenerator] = [:]
    private var readers: [String: FrameReader] = [:]
    private var looking: Task<Cutout.Speaker, Never>?
    private var sizes: [String: CGSize] = [:]
    private var loaded: CheckedContinuation<Void, any Error>?
    private let scale: CGFloat = NSScreen.main?.backingScaleFactor ?? 2

    init(take: Take) {
        self.take = take
        super.init()
    }

    /// `width` is the finished picture's long side in pixels; layout happens at that size divided by the screen's own scale.
    func open(film: [String: Any], words: [RecordingTranscriptWord], pixels: CGFloat) async throws -> FilmLayout {
        close()
        for (key, url) in [("screen", take.movie as URL?), ("camera", take.camera)] {
            guard let url else { continue }
            let generator = AVAssetImageGenerator(asset: AVURLAsset(url: url))
            generator.requestedTimeToleranceBefore = .zero
            generator.requestedTimeToleranceAfter = .zero
            generator.appliesPreferredTrackTransform = true
            generator.maximumSize = CGSize(width: 2560, height: 2560)
            generators[key] = generator
            sizes[key] = try await take.size(of: url)
            readers[key] = await FrameReader.of(url)
        }
        let shelf = take.workFolder.appendingPathComponent("media")
        var made: [String: [String: Any]] = [:]
        var lengths: [String: Double] = [:]
        for (name, entry) in film["media"] as? [String: [String: Any]] ?? [:] {
            guard let file = entry["file"] as? String,
                let one = try? await MadeMedia.read(
                    shelf.appendingPathComponent((file as NSString).lastPathComponent), type: entry["type"] as? String ?? "image", cutout: false)
            else { continue }
            made[name] = ["type": one.type, "url": "film://film/media/\(one.file.lastPathComponent)"]
            if one.type == "video" {
                let eye = AVAssetImageGenerator(asset: AVURLAsset(url: one.file))
                eye.requestedTimeToleranceBefore = .zero
                eye.requestedTimeToleranceAfter = .zero
                eye.appliesPreferredTrackTransform = true
                generators["media:" + name] = eye
                sizes["media:" + name] = CGSize(width: one.width, height: one.height)
                lengths["media:" + name] = one.seconds
            }
        }
        let unit = pixels / 1920 / scale
        let base: CGSize =
            switch film["aspect"] as? String {
            case "9:16": CGSize(width: 1080, height: 1920)
            case "1:1": CGSize(width: 1080, height: 1080)
            default: CGSize(width: 1920, height: 1080)
            }
        let size = CGSize(width: base.width * unit, height: base.height * unit)
        let setup = WKWebViewConfiguration()
        setup.setURLSchemeHandler(self, forURLScheme: "film")
        setup.websiteDataStore = .nonPersistent()
        setup.preferences.javaScriptCanOpenWindowsAutomatically = false
        // Written scenes run in here. The page has no internet: one lock in the page's own policy, a second in WebKit, a third on navigation.
        // Calls between browsers (WebRTC) ignore all three, so WebKit is told to leave them out altogether.
        if setup.preferences.responds(to: Selector(("_setPeerConnectionEnabled:"))) {
            setup.preferences.setValue(false, forKey: "peerConnectionEnabled")
        }
        if sealed == nil {
            sealed = try await WKContentRuleListStore.default().compileContentRuleList(
                forIdentifier: "sealed",
                encodedContentRuleList: "["
                    + ["http:", "https:", "ws:", "wss:", "ftp:", "file:"].map { #"{"trigger":{"url-filter":"^\#($0)"},"action":{"type":"block"}}"# }
                    .joined(separator: ",") + "]")
        }
        if let sealed { setup.userContentController.add(sealed) }
        setup.userContentController.add(self, name: "building")
        let web = WKWebView(frame: CGRect(origin: .zero, size: size), configuration: setup)
        self.web = web
        web.navigationDelegate = self
        window = NSWindow(
            contentRect: CGRect(origin: CGPoint(x: -20_000, y: -20_000), size: size), styleMask: .borderless, backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.contentView = web
        window.orderBack(nil)
        let page = serial
        try await withCheckedThrowingContinuation {
            loaded = $0
            Task {
                try? await Task.sleep(for: .seconds(30))
                if page == serial { arrived(CutError("The film's page did not open.")) }
            }
            web.load(URLRequest(url: URL(string: "film://film/index.html")!))
        }

        var film = film
        film["unit"] = unit
        film["media"] = nil
        film["shots"] = nil
        building = -1
        codes = []
        film["scenes"] = (film["scenes"] as? [[String: Any]] ?? []).map { scene in
            var scene = scene
            if let code = scene["code"] as? String {
                scene["code"] = nil
                scene["module"] = "film://film/scene-\(codes.count).js"
                codes.append(code)
            }
            return scene
        }
        let laid = try await js(
            """
            for (let i = 0; !window.FILM && i < 200; i++) await new Promise(r => setTimeout(r, 20));
            const r = await FILM.load(film, words, { size: sizes, made, length: lengths, frame: (k, t) => `film://film/frame?k=${k}&t=${(Math.round(t * 30) / 30).toFixed(4)}` });
            return JSON.stringify({ ...r, problems: FILM.check(film, words, r) });
            """,
            [
                "film": film, "words": words.map { ["text": $0.displayText, "start": $0.start, "end": $0.end] },
                "sizes": sizes.mapValues { [$0.width, $0.height] }, "made": made, "lengths": lengths,
            ], limit: 45)
        guard let text = laid as? String, let o = try JSONSerialization.jsonObject(with: Data(text.utf8)) as? [String: Any] else {
            throw CutError("The film could not be laid out.")
        }
        func list(_ key: String) -> [[String: Any]] { o[key] as? [[String: Any]] ?? [] }
        func n(_ value: Any?) -> Double { (value as? NSNumber)?.doubleValue ?? 0 }
        return FilmLayout(
            duration: n(o["duration"]), width: Int(base.width * pixels / 1920), height: Int(base.height * pixels / 1920),
            voice: list("segments").map { .init(from: n($0["src0"]), to: n($0["src1"]), at: n($0["at"])) },
            events: list("events").map { .init(time: n($0["t"]), kind: $0["kind"] as? String ?? "") },
            scenes: list("scenes").map {
                .init(
                    kind: $0["kind"] as? String ?? "", at: n($0["at"]), length: n($0["dur"]),
                    heard: ($0["heard"] as? [[Any]] ?? []).map { ($0.first as? String ?? "", n($0.last)) })
            },
            bed: o["bed"] as? String ?? "calm", sounds: o["sounds"] as? String ?? "", problems: o["problems"] as? [String] ?? [], palette: o["palette"] as? String ?? "",
            broken: Set((o["broken"] as? [NSNumber] ?? []).map(\.intValue)),
            plan: (o["plan"] as? [String: Any]).flatMap { try? JSONSerialization.data(withJSONObject: $0) }.map { String(decoding: $0, as: UTF8.self) })
    }

    func picture(at time: Double) async throws -> CGImage {
        _ = try await js("await FILM.seek(t); return 1", ["t": time], limit: 60)
        // Somebody may have pressed Stop while the page was thinking.
        guard let web else { throw CancellationError() }
        let setup = WKSnapshotConfiguration()
        setup.afterScreenUpdates = true
        let image = try await web.takeSnapshot(configuration: setup)
        guard let picture = image.cgImage(forProposedRect: nil, context: nil, hints: nil) else { throw CutError("A frame could not be drawn.") }
        return picture
    }

    func close() {
        serial += 1
        stopped = []
        arrived(CancellationError())
        web?.configuration.userContentController.removeAllScriptMessageHandlers()
        web?.stopLoading()
        web?.navigationDelegate = nil
        window?.close()
        web = nil
        window = nil
        generators = [:]
        readers = [:]
        sizes = [:]
        looking = nil
    }

    func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage) {
        building = (message.body as? NSNumber)?.intValue ?? building
    }

    /// A written scene could loop for ever, so every call into the page has a limit.
    private func js(_ code: String, _ arguments: [String: Any], limit: Double) async throws -> Any? {
        guard let web else { throw CutError("The film was closed.") }
        do {
            return try await withCheckedThrowingContinuation { (done: CheckedContinuation<Any?, any Error>) in
                var waiting = true
                func finish(_ result: Result<Any?, any Error>) {
                    if waiting {
                        waiting = false
                        done.resume(with: result)
                    }
                }
                web.callAsyncJavaScript(code, arguments: arguments, in: nil, in: .page) { finish($0.map { $0 as Any? }) }
                Task {
                    try? await Task.sleep(for: .seconds(limit))
                    if waiting {
                        let scene = building
                        close()
                        finish(.failure(StuckScene(scene: scene)))
                    }
                }
            }
        } catch let stuck as StuckScene { throw stuck } catch {
            throw CutError(
                "The film could not be drawn: \(((error as NSError).userInfo["WKJavaScriptExceptionMessage"] as? String) ?? error.localizedDescription)"
            )
        }
    }

    // MARK: Files and frames for the page

    func webView(_ webView: WKWebView, start task: any WKURLSchemeTask) {
        let url = task.request.url!
        let id = ObjectIdentifier(task)
        let page = serial
        stopped.remove(id)
        Task { @MainActor in
            do {
                let (data, type) = try await answer(url)
                guard page == serial, !stopped.contains(id) else { return }
                task.didReceive(
                    HTTPURLResponse(
                        url: url, statusCode: 200, httpVersion: nil, headerFields: ["Content-Type": type, "Content-Length": "\(data.count)"])!)
                task.didReceive(data)
                task.didFinish()
            } catch { if page == serial, !stopped.contains(id) { task.didFailWithError(error) } }
        }
    }
    func webView(_ webView: WKWebView, stop task: any WKURLSchemeTask) { stopped.insert(ObjectIdentifier(task)) }

    /// Asked by many frames at once, answered once.
    private func speaker(_ generator: AVAssetImageGenerator) async -> Cutout.Speaker {
        if let looking { return await looking.value }
        let task = Task {
            let length = ((try? await generator.asset.load(.duration)) ?? .zero).seconds
            var images: [CGImage] = []
            for part in [0.1, 0.3, 0.5, 0.7, 0.9] {
                if let image = try? await generator.image(at: CMTime(seconds: length * part, preferredTimescale: 600)).image { images.append(image) }
            }
            return await Cutout.speaker(in: images)
        }
        looking = task
        return await task.value
    }

    private func answer(_ url: URL) async throws -> (Data, String) {
        if url.path == "/frame" {
            let query = Dictionary(
                uniqueKeysWithValues: (URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems ?? []).map { ($0.name, $0.value ?? "") })
            let asked = query["k"] ?? "screen"
            let key = asked == "cutout" ? (generators["camera"] == nil ? "screen" : "camera") : asked
            let time = (Double(query["t"] ?? "") ?? 0) - (key == "camera" ? take.cameraLead : 0)
            guard let generator = generators[key] else { throw CutError("No \(key) picture in this take.") }
            // Clips made by Sloosh are short and loop, so they keep the exact way.
            if asked == key, let reader = readers[key], let data = await reader.jpeg(at: time) {
                return (data, "image/jpeg")
            }
            let image = try await generator.image(at: CMTime(seconds: max(0, time), preferredTimescale: 600)).image
            if asked == "cutout" { return (try await Cutout.cut(speaker(generator), from: image), "image/png") }
            guard let data = NSBitmapImageRep(cgImage: image).representation(using: .jpeg, properties: [.compressionFactor: 0.92]) else {
                throw CutError("A frame could not be read.")
            }
            return (data, "image/jpeg")
        }
        let name = url.lastPathComponent
        if name.hasPrefix("scene-"), let index = Int(name.dropFirst(6).prefix { $0.isNumber }), codes.indices.contains(index) {
            return (Data(codes[index].utf8), "text/javascript")
        }
        if url.path.hasPrefix("/media/") {
            return (
                try Data(contentsOf: take.workFolder.appendingPathComponent("media/" + name)),
                ["png": "image/png", "webp": "image/webp"][url.pathExtension] ?? "image/jpeg"
            )
        }
        guard ["index.html", "film.js", "ground.js", "templates.js", "made.js", "captions.js", "three.js", "letters.js"].contains(name),
            let file = Bundle.main.resourceURL?.appendingPathComponent("Film/\(name)")
        else { throw CutError("Unknown file.") }
        return (try Data(contentsOf: file), name.hasSuffix("html") ? "text/html" : "text/javascript")
    }

    func webView(_ webView: WKWebView, decidePolicyFor action: WKNavigationAction) async -> WKNavigationActionPolicy {
        action.request.url?.absoluteString == "film://film/index.html" && loaded != nil ? .allow : .cancel
    }
    private func arrived(_ error: (any Error)? = nil) {
        guard let waiting = loaded else { return }
        loaded = nil
        if let error { waiting.resume(throwing: error) } else { waiting.resume() }
    }
    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) { arrived() }
    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: any Error) { arrived(error) }
    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: any Error) { arrived(error) }
    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) { arrived(CutError("The film's page stopped. Try again.")) }
}
