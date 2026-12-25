//  Brand.swift
//  Every place the product's name or a partner's address is written down. A rename starts and ends here and in build.sh.

import SwiftUI

nonisolated enum Brand {
    static let name = "Gibbon"
    /// The library lives here. Shipped data: do not change it without moving people's recordings.
    static let folder = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0].appendingPathComponent(
        name, isDirectory: true)
    /// What the model sees Gibbon's own editing tools as.
    static let server = "gibbon"

    enum Key {
        static let choices = "gibbonChoices", engine = "gibbonEngine", model = "gibbonModel", references = "gibbonStudiesReferences",
            command = "gibbonAgentCommand", met = "gibbonMet-", guests = "gibbonGuests", guest = "gibbonGuest"
    }

    static func temporary(_ purpose: String) -> URL {
        FileManager.default.temporaryDirectory.appendingPathComponent("gibbon-\(purpose)-\(UUID().uuidString)", isDirectory: true)
    }
}

nonisolated enum Sloosh {
    static let address = "https://mcp.sloosh.ai/mcp"
    /// Pictures and clips are only ever fetched from here.
    static let hosts = ["shopos.ai", "sloosh.ai"]
    /// The only Sloosh tools a model may call for Gibbon.
    static let tools = ["get_account", "create", "status", "find"]

    static func trusts(_ url: URL?) -> Bool {
        guard let url, url.scheme == "https", let host = url.host()?.lowercased() else { return false }
        return hosts.contains { host == $0 || host.hasSuffix("." + $0) }
    }
}
