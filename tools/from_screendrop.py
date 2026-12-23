"""Turns a fresh copy of Screendrop's App folder into Gibbon's: new names, and the few things that need Xcode swapped out.
Only needed to pull in a newer Screendrop. See UPSTREAM.md. Run it in a folder that holds the new App/."""
import re,pathlib
A=pathlib.Path('App')
for f in A.rglob('*'):
    if f.suffix not in('.swift','.plist','.entitlements'): continue
    s=f.read_text(); keep={}
    def hide(m): k=f'\x00{len(keep)}\x00'; keep[k]=m.group(0); return k
    s=re.sub(r'(github\.com|githubusercontent\.com|x\.com|twitter\.com)[^\s"\')]*',hide,s)
    s=s.replace('com.fayazahmed.','ai.sloosh.gibbon.').replace('Screendrop','Gibbon').replace('screendrop','gibbon')
    for k,v in keep.items(): s=s.replace(k,v)
    f.write_text(s)
for p in list(A.rglob('*Screendrop*')):
    p.rename(p.with_name(p.name.replace('Screendrop','Gibbon')))
def sub(f,*prs):
    p=A/f; s=p.read_text()
    for a,b in prs:
        assert a in s,(f,a); s=s.replace(a,b)
    p.write_text(s)
def entry(f,host='EnvironmentValues'):
    p=A/f; s=p.read_text()
    def r(m):
        n,t,d=m.group(1),m.group(2),m.group(3)
        if not t: t='Bool'
        if host=='FocusedValues':
            b=t.rstrip('?'); return f'private struct {n}Key: FocusedValueKey {{ typealias Value = {b} }}\n    var {n}: {b}? {{ get {{ self[{n}Key.self] }} set {{ self[{n}Key.self] = newValue }} }}'
        return f'private struct {n}Key: EnvironmentKey {{ static let defaultValue: {t} = {d} }}\n    var {n}: {t} {{ get {{ self[{n}Key.self] }} set {{ self[{n}Key.self] = newValue }} }}'
    s=re.sub(r'@Entry var (\w+)(?:: ([\w?]+))?(?: = ([^\n]+))?',r,s); p.write_text(s)
for f in('StudioTimelineBlocks.swift','AnnotationInspectorStyle.swift','OnboardingLogo.swift'): entry(f)
entry('StudioCommands.swift','FocusedValues')
(A/'ContentView.swift').unlink()
for f in('StudioCameraCutout.swift','StudioMetalScreenRenderer.swift','StudioMorphCameraRenderer.swift','StudioCameraBeauty.swift'):
    sub(f,('device.makeDefaultLibrary()','device.gibbonLibrary()'))
sub('RecordingExportFeedback.swift',('import DockProgress\n',''),('DockProgress.resetProgress()','NSApp.dockTile.badgeLabel = nil'),('DockProgress.progress = average','NSApp.dockTile.badgeLabel = "\\(Int(average * 100))%"'))
(A/'UpdaterManager.swift').write_text('''//
//  UpdaterManager.swift
//  Gibbon
//
//  Gibbon has no update feed yet. The original pointed Sparkle at Screendrop's
//  releases, which would have replaced this app with that one.
//

import Combine
import Foundation

@MainActor
final class UpdaterManager: NSObject, ObservableObject {
    static let shared = UpdaterManager()
    @Published var canCheckForUpdates = false
    @Published private(set) var availableUpdateVersion: String?
    var automaticallyChecksForUpdates = false
    func start() {}
    func checkForUpdateInformation() {}
    func checkForUpdates() {}
}
''')
(A/'RuntimeMetalLibrary.swift').write_text('''//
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
              let made = try? makeLibrary(source: sources.joined(separator: "\\n"), options: nil) else { return nil }
        gibbonLibraries[registryID] = made
        return made
    }
}
''')
# On-device category model needs the FoundationModels macros: file by the rules instead.
p=A/'CaptureLibraryAnalyzer.swift'; s=p.read_text()
s=re.sub(r'\n\s*@Guide\([^\n]*\)(?=\n)','',s).replace('    @Generable\n',''); p.write_text(s)
