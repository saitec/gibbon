//  dmg.swift
//  Tells Finder how Gibbon's install window looks: its size, its picture, and where the icon and the folder sit.
//  Finder keeps that in a file called .DS_Store. This writes the file itself, so nothing has to click around in Finder.
//  swift tools/dmg.swift /Volumes/Gibbon        with the disk open, and the picture at .background/window.tiff
//  The places are also in tools/installer.swift. Change both.

import Foundation

let disk = CommandLine.arguments[1], picture = disk + "/.background/window.tiff"
let size = (wide: 720, high: 460), bar = 32, icon = 144
let places = [("Applications", 560, 250), ("Gibbon.app", 205, 250)]

func big(_ n: Int) -> Data { withUnsafeBytes(of: UInt32(n).bigEndian) { Data($0) } }
func blob(_ d: Data) -> Data { "blob".data(using: .ascii)! + big(d.count) + d }
func plist(_ d: [String: Any]) throws -> Data { try PropertyListSerialization.data(fromPropertyList: d, format: .binary, options: 0) }

// Finder finds the picture through an alias. Swift hides the old call that makes one, but it's still in the system.
func alias(_ path: String) -> Data {
    typealias Make = @convention(c) (UnsafePointer<CChar>?, UnsafePointer<CChar>, UInt32, UnsafeMutablePointer<UnsafeMutablePointer<UnsafeMutableRawPointer>?>, UnsafeMutablePointer<UInt8>?) -> Int32
    typealias Size = @convention(c) (UnsafeMutablePointer<UnsafeMutableRawPointer>) -> Int
    let system = dlopen("/System/Library/Frameworks/CoreServices.framework/CoreServices", RTLD_NOW)
    guard let make = dlsym(system, "FSNewAliasFromPath"), let measure = dlsym(system, "GetAliasSize") else { fatalError("This macOS can't make an alias any more.") }
    var handle: UnsafeMutablePointer<UnsafeMutableRawPointer>?
    let trouble = unsafeBitCast(make, to: Make.self)(nil, path, 0, &handle, nil)
    guard trouble == 0, let handle else { fatalError("No alias for \(path): \(trouble)") }
    return Data(bytes: handle.pointee, count: unsafeBitCast(measure, to: Size.self)(handle))
}

func record(_ name: String, _ code: String, _ value: Data) -> Data {
    big(name.utf16.count) + name.data(using: .utf16BigEndian)! + code.data(using: .ascii)! + value
}
let window = try plist(["WindowBounds": "{{240, 260}, {\(size.wide), \(size.high + bar)}}", "ShowSidebar": false, "ShowToolbar": false, "ShowTabView": false,
    "ShowStatusBar": false, "ShowPathbar": false, "ContainerShowSidebar": false, "PreviewPaneVisibility": false, "SidebarWidth": 0])
let view = try plist(["viewOptionsVersion": 1, "backgroundType": 2, "backgroundImageAlias": alias(picture), "backgroundColorRed": 1.0, "backgroundColorGreen": 1.0,
    "backgroundColorBlue": 1.0, "iconSize": Double(icon), "textSize": 13.0, "gridSpacing": 100.0, "gridOffsetX": 0.0, "gridOffsetY": 0.0, "scrollPositionX": 0.0,
    "scrollPositionY": 0.0, "arrangeBy": "none", "labelOnBottom": true, "showIconPreview": false, "showItemInfo": false])
let mark = try URL(fileURLWithPath: picture).bookmarkData()
let type = { (s: String) in s.data(using: .ascii)! }
// Sorted by name, then by code. Finder looks things up that way.
var records = [record(".", "bwsp", blob(window)), record(".", "icvl", type("type") + type("icnv")), record(".", "icvp", blob(view)),
    record(".", "pBBk", blob(mark)), record(".", "vSrn", type("long") + big(1))]
for (name, x, y) in places { records.append(record(name, "Iloc", blob(big(x) + big(y) + big(0xFFFF_FFFF) + big(0xFFFF_0000)))) }

// One page of records, and around it the little file system every .DS_Store has inside.
let leaf = big(0) + big(records.count) + records.reduce(Data(), +), room = 13                       // 2^13 = 8192 bytes
guard leaf.count <= 1 << room else { fatalError("Too much for one page: \(leaf.count) bytes") }
var file = Data(count: 4 + (2 << room))
func write(_ d: Data, at spot: Int) { file.replaceSubrange((4 + spot)..<(4 + spot + d.count), with: d) }
file.replaceSubrange(0..<4, with: big(1))
write(type("Bud1") + big(2048) + big(2048) + big(2048) + big(0x100C) + big(0x87) + big(0x200B) + big(0), at: 0)
write(big(2) + big(0) + big(records.count) + big(1) + big(4096), at: 32)
write(leaf, at: 1 << room)
var book = big(3) + big(0) + big(2048 | 11) + big(32 | 5) + big((1 << room) | room) + Data(count: 253 * 4)
book += big(1) + Data([4]) + type("DSDB") + big(1)
for power in 0..<32 { book += [5, 11, room].contains(power) || power < 5 || power == 31 ? big(0) : big(1) + big(1 << power) }
write(book, at: 2048)
try file.write(to: URL(fileURLWithPath: disk + "/.DS_Store"))
