//  TinyWindow.swift
//  Holds the film being made, and brings it to the person when it is done. What they see is in MakePage.swift.

import AppKit
import Observation

@MainActor @Observable
final class TinyWindow {
    static let shared = TinyWindow()
    private(set) var cutter: Cutter?
    var isBusy: Bool { if case .working = cutter?.stage { true } else { false } }

    /// `quietly` keeps the person in the app they are in, for when a chat asks for the film.
    func show(_ session: RecordingSession, quietly: Bool = false) {
        if case .working = cutter?.stage {
            // One film at a time. A new recording still opens, to watch and share, and can become a film after this one.
            if let cutter, Home.id(cutter.take.session) != Home.id(session) { return Home.shared.open(session, making: false, quietly: quietly) }
        } else {
            hold(session).recall()
        }
        Home.shared.open(session, making: true, quietly: quietly)
    }

    @discardableResult private func hold(_ session: RecordingSession) -> Cutter {
        let new = Cutter(take: Take(session: session))
        new.ended = { [weak self, weak new] in if let new { self?.finish(new) } }
        cutter = new
        return new
    }

    /// The next version of a finished film, or the files to hand out.
    func run(_ errand: Cutter.Errand, _ session: RecordingSession) {
        guard !isBusy else { return }
        let new = hold(session)
        new.errand = errand
        new.wantsLink = false
        new.start()
        Home.shared.making = true
    }

    /// The link the person asked for while choosing. If it fails, the button on the film's page is still there.
    private func share(_ film: URL, of session: RecordingSession) {
        guard Home.shared.canLink() else { return }
        let title = Home.shared.item(Home.id(session))?.title ?? Brand.name
        Task {
            do { _ = try await Home.shared.makeLink(for: film, title: title) } catch { NSLog("Gibbon could not make the link: \(error.localizedDescription)") }
        }
    }

    #if DEBUG
        @discardableResult func pose(_ session: RecordingSession) -> Cutter {
            hold(session)
        }
    #endif

    /// A finished film takes the place of the card. Someone busy with another recording is left alone: the film waits in the pane.
    private func finish(_ cutter: Cutter) {
        let home = Home.shared
        home.recount()
        if case .done(let film) = cutter.stage { home.reload(film) }
        if case .done(let film) = cutter.stage, cutter.wantsLink { share(film, of: cutter.take.session) }
        let elsewhere = NSApp.isActive && home.place != .item(Home.id(cutter.take.session)) && home.place != .everything
        guard !elsewhere else { return }
        if case .done(let film) = cutter.stage { home.open(cutter.take.session, film: film, quietly: true) } else {
            home.open(cutter.take.session, film: cutter.errand.film, making: true, quietly: true)
        }
    }
}
