import Foundation

@main struct Tests {
  static func main() throws {
    let fm = FileManager.default
    let base = URL(fileURLWithPath: fm.currentDirectoryPath).appendingPathComponent(".build")
      .appendingPathComponent("BentoClean-Test-" + UUID().uuidString)
    func folder(_ relative: String) throws -> URL {
      let u = base.appendingPathComponent(relative)
      try fm.createDirectory(at: u, withIntermediateDirectories: true)
      return u
    }
    let user = try folder("Library")
    let system = try folder("SharedLibrary")
    defer { try? fm.removeItem(at: base) }
    let apps = try folder("Applications")
    func fixture(_ name: String, _ id: String) throws -> URL {
      let contents = try folder("Applications/\(name).app/Contents")
      let info = [
        "CFBundleIdentifier": id, "CFBundleName": name, "CFBundlePackageType": "APPL",
        "CFBundleExecutable": name,
      ]
      try PropertyListSerialization.data(fromPropertyList: info, format: .xml, options: 0)
        .write(to: contents.appendingPathComponent("Info.plist"))
      let bin = try folder("Applications/\(name).app/Contents/MacOS").appendingPathComponent(name)
      try Data("test only".utf8).write(to: bin)
      try fm.setAttributes([.posixPermissions: 0o755], ofItemAtPath: bin.path)
      return contents.deletingLastPathComponent()
    }
    let target = try fixture("Slate", "org.example.slate")
    let apple = try fixture("System", "com.apple.Fake")
    let unsafe = try fixture("Invalid", "../bad")
    let fake = try folder("Applications/Fake.app")
    let alias = apps.appendingPathComponent("Link.app")
    try fm.createSymbolicLink(at: alias, withDestinationURL: target)
    let cache = try folder("Library/Caches/org.example.slate")
    let similar = try folder("Library/Caches/org.example.slatepad")
    let extra = try folder("Library/Caches/org.example.slate.helper")
    let data = try folder("Library/Application Support/Slate")
    let nested = try folder("Library/Application Support/Example/Slate")
    let otherProduct = try folder("Library/Application Support/Example/Slate Pro")
    let container = try folder("Library/Containers/org.example.slate")
    let config = try folder(".config/slate")
    let shared = try folder("SharedLibrary/Application Support/Slate")
    let pref = try folder("Library/Preferences").appendingPathComponent("org.example.slate.plist")
    try Data("hello".utf8).write(to: pref)
    let outside = try folder("Documents/Slate")
    try fm.createSymbolicLink(
      at: user.appendingPathComponent("WebKit"),
      withDestinationURL: outside.deletingLastPathComponent())
    let link = cache.deletingLastPathComponent().appendingPathComponent("Slate")
    try fm.createSymbolicLink(at: link, withDestinationURL: outside)
    var checks = 0
    func check(_ ok: Bool, _ message: String) {
      guard ok else {
        print("FAIL: " + message)
        try? fm.removeItem(at: base)
        exit(1)
      }
      checks += 1
    }
    check(
      DiskAccess.evaluate([.readable, .readable, .readable, .missing]) == .on,
      "accessible protected folders should show on")
    check(
      DiskAccess.evaluate([.blocked, .missing, .blocked]) == .off, "blocked folders must show off")
    check(
      DiskAccess.evaluate([.missing, .missing]) == .unknown, "missing paths do not prove a grant")
    check(
      DiskAccess.evaluate([.readable, .blocked]) == .limited, "partial access should not show full")
    check(
      DiskAccess.evaluate([.readable]) == .unknown,
      "one readable folder cannot establish full access")
    check(
      DiskAccess.probe(user) == .readable && DiskAccess.probe(link) != .readable,
      "probe followed a redirected path")
    check(
      DiskAccess.probe(base.appendingPathComponent("absent")) == .missing,
      "missing folder reported as denied")
    check(
      DiskAccess.resetArguments == ["reset", "SystemPolicyAllFiles", "local.apptrail.Uninstaller"],
      "must target only BentoClean Full Disk Access")
    for u in [apple, unsafe, fake, alias, outside] {
      check((try? Product(u)) == nil, "accepted unsafe target \(u)")
    }
    let app = try Product(target)
    let runtimeCache = try folder("Runtime/C")
    let runtimeTemp = try folder("Runtime/T")
    let scanner = ScannerEngine(user: user, system: system, runtime: [runtimeCache, runtimeTemp])
    let helperInfo = try folder(
      "Applications/Slate.app/Contents/Library/LoginItems/Slate Agent.app/Contents")
    try PropertyListSerialization.data(
      fromPropertyList: ["CFBundleIdentifier": "org.example.sidecar"], format: .binary, options: 0
    ).write(to: helperInfo.appendingPathComponent("Info.plist"))
    let helper = try folder("Library/Caches/org.example.sidecar")
    let archived = try folder("Library/Logs/DiagnosticReports/Retired/Slate-2026-01-01.ips")
    let darwin = try folder("Runtime/C/org.example.slate.helper")
    let browser = try folder("Runtime/T/com.apple.WebKit.GPU+org.example.slate")
    let hidden = try folder("Runtime/T/.org.example.slate.abcdef")
    let network = try folder("Library/Caches/com.apple.nsurlsessiond/Downloads/org.example.slate")
    let group = try folder("Library/Group Containers/ABC1234567.org.example.slate.notifications")
    let updater = try folder("Library/Caches/slate-updater")
    let homeDot = try folder(".slate")
    let service = try folder("SharedLibrary/LaunchDaemons").appendingPathComponent(
      "unrelated-name.plist")
    try PropertyListSerialization.data(
      fromPropertyList: ["ProgramArguments": [target.path + "/Contents/MacOS/Slate", "--start"]],
      format: .binary, options: 0
    ).write(to: service)
    _ = try folder("Runtime/C/org.example.slates")
    _ = try folder("Runtime/T/.org.example.slateX.abcdef")
    _ = try folder("Library/Group Containers/group.org.example.slatepad")
    _ = try folder("Library/Caches/Slatepad-updater")
    _ = try folder(".slatebook")
    let expanded = [
      helper, archived, darwin, browser, hidden, network, group, updater, homeDot, service,
    ]
    let result = scanner.scan(app)
    let found = Set(result.rows.map { $0.url.path })
    check(
      found
        == Set(
          ([target, cache, extra, data, nested, container, pref, shared, config] + expanded).map(
            \.path)),
      "missing \(expanded.filter { !found.contains($0.path) }), extra \(found.subtracting(([target,cache,extra,data,nested,container,pref,shared,config]+expanded).map(\.path)))"
    )
    let earlier = Date(timeIntervalSince1970: 50)
    let later = Date(timeIntervalSince1970: 100)
    check(UsageOrder.oldest.precedes(earlier, later), "oldest order")
    check(UsageOrder.newest.precedes(later, earlier), "newest order")
    check(
      !UsageOrder.oldest.precedes(nil, earlier) && !UsageOrder.newest.precedes(nil, later),
      "unknown dates must stay last")
    check(UsageOrder.newest.precedes(later, nil), "known date sorted behind unknown")
    check(
      FileCategory.of(result.rows.first(where: { $0.id == cache.path })!) == .cache,
      "cache category")
    check(
      FileCategory.of(result.rows.first(where: { $0.id == container.path })!) == .containers,
      "container category")
    check(
      FileCategory.of(result.rows.first(where: { $0.id == pref.path })!) == .preferences,
      "preferences category")
    let eligible = result.selectable()
    check(
      eligible.contains(target.path) && eligible.contains(helper.path)
        && eligible.contains(data.path), "bulk omitted eligible matches")
    check(
      eligible.isDisjoint(with: [service.path, group.path, homeDot.path, shared.path]),
      "bulk selection included protected items")
    check(
      result.selectable(.direct) == Set([cache.path, pref.path]),
      "settings section selected wrong rows")
    check(result.selectable(.shared).isEmpty, "selected protected section")
    check(result.selecting(false, from: eligible).isEmpty, "deselect all left a selection")
    check(
      result.selecting(false, from: eligible, section: .review).contains(target.path),
      "clearing review deselected app")
    check(result.selecting(true, from: []) == eligible, "select all did not select all eligible")
    check(!scanner.remove(result, selected: []).errors.isEmpty, "empty removal allowed")
    check(
      result.selectable(includeShared: true).contains(group.path), "shared opt-in omitted group")
    check(
      result.selectable(includeShared: true).isDisjoint(with: [
        shared.path, service.path, homeDot.path,
      ]), "opt-in unlocked system or home items")
    check(
      !scanner.remove(result, selected: [group.path]).errors.isEmpty
        && fm.fileExists(atPath: group.path), "group moved without opt-in")
    let groupOnly = scanner.remove(result, selected: [group.path], includeShared: true)
    check(
      groupOnly.moved.count == 1 && restore(groupOnly.moved).errors.isEmpty,
      "shared opt-in could not move and restore")
    let only = scanner.remove(result, selected: [updater.path])
    check(
      only.errors.isEmpty && only.moved.count == 1 && !fm.fileExists(atPath: updater.path)
        && fm.fileExists(atPath: target.path), "file-only selection affected app")
    check(restore(only.moved).errors.isEmpty, "cannot restore file-only cleanup")
    let nativeURL = try fixture("Loom", "com.loom.desktop.native")
    let nativeCache = try folder("Library/Caches/com.loom.desktop.native")
    let younger = try Product(nativeURL)
    check(
      scanner.scan(younger).selectable(.direct).contains(nativeCache.path),
      "historical alias hid the current ID")
    let extraHit = try folder("Extras/org.example.slate.install")
    let nestedHit = try folder("Extras/org.example.slate.install/Slate")
    let inApp = try folder("Applications/Slate.app/Resources/Slate")
    let secondary = IndexedSearch.filter(
      [
        extraHit.path, nestedHit.path, inApp.path, cache.path, similar.path, data.path,
        extraHit.path, base.appendingPathComponent(".Trash/Slate").path,
      ], report: result)
    check(
      secondary.map(\.path) == [extraHit.path],
      "index included duplicates, unrelated names or Trash")
    let defaults = Set(result.rows.filter(\.suggested).map { $0.url.path })
    check(defaults == Set([target, cache, pref].map(\.path)), "unsafe defaults \(defaults)")
    check(
      result.rows.first { $0.url.path == shared.path }?.locked == true,
      "shared files must stay locked")
    check(
      !found.contains(similar.path) && !found.contains(link.path), "followed link or partial name")
    check(estimate(pref) == 5, "wrong size")
    try fm.moveItem(at: cache, to: base.appendingPathComponent("old"))
    try fm.createSymbolicLink(at: cache, withDestinationURL: outside)
    let invalid = scanner.remove(result, selected: defaults)
    check(
      invalid.moved.isEmpty && !invalid.errors.isEmpty && fm.fileExists(atPath: target.path),
      "changed path should stop cleanup before any move")
    let fresh = scanner.scan(app)
    let bad = scanner.remove(fresh, selected: [target.path, shared.path])
    check(bad.moved.isEmpty && !bad.errors.isEmpty, "shared selection allowed")
    let wrong = scanner.remove(fresh, selected: [target.path, outside.path])
    check(wrong.moved.isEmpty && !wrong.errors.isEmpty, "arbitrary path allowed")
    let selected: Set<String> = [target.path, pref.path]
    let done = scanner.remove(fresh, selected: selected)
    check(done.errors.isEmpty && done.moved.count == 2, "Trash failed \(done.errors)")
    check(
      !fm.fileExists(atPath: target.path) && !fm.fileExists(atPath: pref.path),
      "selection not moved")
    for u in [similar, extra, outside, data, shared, container, nested, otherProduct] {
      check(fm.fileExists(atPath: u.path), "modified unrelated data")
    }
    try Data("newer".utf8).write(to: pref)
    let conflict = restore(done.moved)
    check(
      conflict.moved.count == 1 && !conflict.errors.isEmpty
        && (try? Data(contentsOf: pref)) == Data("newer".utf8), "overwrote replacement on undo")
    try fm.removeItem(at: pref)
    let restored = restore(conflict.moved)
    check(
      restored.errors.isEmpty && fm.fileExists(atPath: target.path)
        && fm.fileExists(atPath: pref.path), "restore failed \(restored.errors)")
    print("PASS — \(checks) checks, including real Trash and restore on disposable fixtures")
  }
}
