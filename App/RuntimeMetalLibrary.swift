//
//  RuntimeMetalLibrary.swift
//  Gibbon
//
//  Compiles the bundled .metal sources on first use, so the app builds with
//  only the Command Line Tools (the offline `metal` compiler needs Xcode).
//

import Foundation
import Metal

nonisolated private let gibbonLibraryLock = NSLock()
nonisolated(unsafe) private var gibbonLibraries: [UInt64: MTLLibrary] = [:]

extension MTLDevice {
    nonisolated func gibbonLibrary() -> MTLLibrary? {
        gibbonLibraryLock.lock()
        defer { gibbonLibraryLock.unlock() }
        if let made = gibbonLibraries[registryID] { return made }
        let sources = (Bundle.main.urls(forResourcesWithExtension: "metal", subdirectory: nil) ?? [])
            .sorted { $0.lastPathComponent < $1.lastPathComponent }
            .compactMap { try? String(contentsOf: $0, encoding: .utf8) }
        guard !sources.isEmpty,
              let made = try? makeLibrary(source: sources.joined(separator: "\n"), options: nil) else { return nil }
        gibbonLibraries[registryID] = made
        return made
    }
}
