import Foundation
import Security

enum BentoItem: String, CaseIterable, Identifiable {
  case app = "BentoClean"
  case window = "BentoSnap"
  case clip = "BentoClip"
  case bar = "BentoBar"
  var id: String { rawValue }
  var identifier: String {
    // Keep original macOS identities so the name change retains each app's preferences.
    switch self {
    case .app: return "local.apptrail.Uninstaller"
    case .window: return "local.trail.WindowTrail"
    case .clip: return "local.trail.ClipTrail"
    case .bar: return "local.trail.BarTrail"
    }
  }
  var summary: String {
    switch self {
    case .app: return "See last use and review files before removal."
    case .window: return "Snap, center and restore windows."
    case .clip: return "Find and pin recently copied text."
    case .bar: return "Group shortcuts and collapse menu bar icons."
    }
  }
  var permission: String {
    switch self {
    case .app: return "Full Disk Access optional"
    case .window: return "Uses Accessibility"
    case .clip: return "Clipboard recording opt-in"
    case .bar: return "Uses the menu bar"
    }
  }
  // Validate the code seal for local builds. Ad hoc signing provides integrity, not publisher identity.
  func isIntact(at url: URL) -> Bool {
    var code: SecStaticCode?
    guard SecStaticCodeCreateWithPath(url as CFURL, [], &code) == errSecSuccess, let code else {
      return false
    }
    return SecStaticCodeCheckValidity(code, SecCSFlags(rawValue: kSecCSCheckNestedCode), nil)
      == errSecSuccess
  }
  func sibling(in directory: URL) -> URL? {
    let app = directory.appendingPathComponent(rawValue + ".app", isDirectory: true)
    let info = app.appendingPathComponent("Contents/Info.plist")
    let file = app.appendingPathComponent("Contents/MacOS/" + rawValue)
    let parent = directory.resolvingSymlinksInPath().path
    guard
      [app, info, file].allSatisfy({ url in
        url.resolvingSymlinksInPath().path == parent
          + String(url.path.dropFirst(directory.path.count))
      }),
      [info, file].allSatisfy({
        (try? $0.resourceValues(forKeys: [.isRegularFileKey]))?.isRegularFile == true
      }),
      let data = try? Data(contentsOf: info),
      let dict = try? PropertyListSerialization.propertyList(from: data, format: nil)
        as? [String: Any],
      dict["CFBundleIdentifier"] as? String == identifier,
      dict["CFBundlePackageType"] as? String == "APPL",
      dict["CFBundleExecutable"] as? String == rawValue,
      FileManager.default.isExecutableFile(atPath: file.path)
    else { return nil }
    return app
  }
}
