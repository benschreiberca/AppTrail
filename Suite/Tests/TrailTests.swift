import Foundation

@main struct TrailTests {
  static func main() throws {
    let fm = FileManager.default
    let root = fm.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    defer { try? fm.removeItem(at: root) }
    precondition(Set(TrailItem.allCases.map(\.identifier)).count == 4)
    let item = TrailItem.bar
    precondition(item.sibling(in: root) == nil)
    let dest = root.appendingPathComponent("BarTrail.app")
    let contents = dest.appendingPathComponent("Contents")
    let binary = contents.appendingPathComponent("MacOS/BarTrail")
    try fm.createDirectory(
      at: binary.deletingLastPathComponent(), withIntermediateDirectories: true)
    try Data("test".utf8).write(to: binary)
    try fm.setAttributes([.posixPermissions: 0o755], ofItemAtPath: binary.path)
    func writeInfo(_ id: String) throws {
      try PropertyListSerialization.data(
        fromPropertyList: [
          "CFBundleIdentifier": id, "CFBundleExecutable": "BarTrail", "CFBundlePackageType": "APPL",
        ], format: .binary, options: 0
      ).write(to: contents.appendingPathComponent("Info.plist"))
    }
    try writeInfo("incorrect.id")
    precondition(item.sibling(in: root) == nil)
    try writeInfo(item.identifier)
    precondition(item.sibling(in: root)?.path == dest.path)
    if item.isIntact(at: dest) {
      print("FAIL — unsigned executable")
      exit(1)
    }
    let parent = URL(fileURLWithPath: ".build/Trail Suite", isDirectory: true)
    for installed in TrailItem.allCases {
      guard let path = installed.sibling(in: parent), installed.isIntact(at: path) else {
        print("FAIL — could not verify", installed.rawValue)
        exit(1)
      }
    }
    let outside = root.appendingPathComponent("Outside.app")
    try fm.moveItem(at: dest, to: outside)
    try fm.createSymbolicLink(at: dest, withDestinationURL: outside)
    precondition(item.sibling(in: root) == nil)
    print("PASS — four identifiers, missing, mismatched and linked bundles, valid sibling")
  }
}
