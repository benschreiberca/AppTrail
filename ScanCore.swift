import Security
import SwiftUI
import UniformTypeIdentifiers

private let fm = FileManager.default
let appID = "local.apptrail.Uninstaller"
// macOS has no public API for the switch itself. Check effective directory access
// without opening documents, reading the privacy database, or requesting new rights.
enum DiskAccess: String {
  enum Probe { case readable, blocked, missing }
  case unknown = "Unknown"
  case on = "On"
  case off = "Off"
  case limited = "Limited"
  case checking = "Checking…"
  static let resetArguments = ["reset", "SystemPolicyAllFiles", appID]
  static func evaluate(_ values: [Probe]) -> DiskAccess {
    let allowed = values.filter { $0 == .readable }.count
    if values.contains(.blocked) { return allowed > 0 ? .limited : .off }
    return allowed >= 2 ? .on : .unknown
  }
  static func probe(_ url: URL) -> Probe {
    guard url.isFileURL, url.standardizedFileURL.path == url.resolvingSymlinksInPath().path else {
      return .missing
    }
    let fd = open(url.path, O_RDONLY | O_DIRECTORY | O_CLOEXEC | O_NOFOLLOW)
    guard fd >= 0 else { return errno == EACCES || errno == EPERM ? .blocked : .missing }
    guard let dir = fdopendir(fd) else {
      close(fd)
      return .missing
    }
    defer { closedir(dir) }
    errno = 0
    if readdir(dir) != nil || errno == 0 { return .readable }
    return errno == EPERM || errno == EACCES ? .blocked : .missing
  }
  static func current() -> DiskAccess {
    let root = fm.homeDirectoryForCurrentUser.appendingPathComponent("Library")
    let paths = [
      "Cookies", "Autosave Information", "Daemon Containers",
      "Application Support/com.apple.sharedfilelist/com.apple.LSSharedFileList.ApplicationRecentDocuments",
    ]
    return evaluate(paths.map { probe(root.appendingPathComponent($0)) })
  }
  static func revokeForThisApp() -> Bool {
    guard Bundle.main.bundleIdentifier == appID else { return false }
    let command = Process()
    command.executableURL = URL(fileURLWithPath: "/usr/bin/tccutil")
    command.arguments = resetArguments
    command.standardOutput = FileHandle.nullDevice
    command.standardError = FileHandle.nullDevice
    do {
      try command.run()
      command.waitUntilExit()
      return command.terminationStatus == 0
    } catch { return false }
  }
}

struct Problem: LocalizedError {
  let errorDescription: String?
  init(_ message: String) { errorDescription = message }
}

// Capture identity as well as path. Never traverse a redirected Library location.
struct Stamp: Equatable {
  let device: dev_t
  let inode: ino_t
  let birth: Int
  let directory: Bool
  init?(_ url: URL) {
    var s = stat()
    guard url.isFileURL, lstat(url.path, &s) == 0,
      s.st_mode & S_IFMT == S_IFDIR || s.st_mode & S_IFMT == S_IFREG,
      url.standardizedFileURL.path == url.resolvingSymlinksInPath().path
    else { return nil }
    device = s.st_dev
    inode = s.st_ino
    birth = s.st_birthtimespec.tv_nsec
    directory = s.st_mode & S_IFMT == S_IFDIR
  }
}

func validID(_ value: String) -> Bool {
  value.count < 200
    && value.range(of: #"^[A-Za-z0-9_-]+(\.[A-Za-z0-9_-]+)+$"#, options: .regularExpression) != nil
    && !value.lowercased().hasPrefix("com.apple.") && value.lowercased() != appID.lowercased()
}

struct Product: Identifiable {
  let url: URL
  let bundleID: String
  let name: String
  let names: Set<String>
  let stamp: Stamp
  var id: String { url.path }
  init(_ input: URL) throws {
    let u = input.standardizedFileURL
    guard u.isFileURL, u.pathExtension.lowercased() == "app",
      !u.path.hasPrefix("/System/"), !u.path.hasPrefix("/Library/Apple/"),
      !u.pathComponents.contains(".Trash"), !u.pathComponents.contains(".Trashes"),
      !u.deletingLastPathComponent().pathComponents.contains(where: {
        $0.lowercased().hasSuffix(".app")
      }),
      !Bundle.main.bundleURL.path.hasPrefix(u.path + "/"),
      let token = Stamp(u), token.directory
    else {
      throw Problem(
        "Choose a standalone application outside the System folder and Trash. Aliases and links are skipped."
      )
    }
    let plist = u.appendingPathComponent("Contents/Info.plist")
    guard Stamp(plist)?.directory == false, let bytes = try? Data(contentsOf: plist),
      let info = try? PropertyListSerialization.propertyList(from: bytes, format: nil)
        as? [String: Any],
      (info["CFBundlePackageType"] as? String ?? "APPL") == "APPL",
      let bid = info["CFBundleIdentifier"] as? String, validID(bid),
      let exec = info["CFBundleExecutable"] as? String, !exec.contains("/"), !exec.isEmpty,
      fm.isExecutableFile(
        atPath: u.appendingPathComponent("Contents/MacOS").appendingPathComponent(exec).path)
    else {
      throw Problem(
        "Choose a third-party Mac app with a valid bundle identifier. Apple apps and BentoClean are protected."
      )
    }
    stamp = token
    url = u
    name = u.deletingPathExtension().lastPathComponent
    bundleID = bid
    names = Set(
      [name, info["CFBundleName"] as? String, info["CFBundleDisplayName"] as? String]
        .compactMap { $0?.lowercased() }.filter {
          $0.count >= 3 && !$0.contains("/") && !$0.hasPrefix(".")
        })
  }
  var running: Bool {
    NSWorkspace.shared.runningApplications.contains {
      $0.bundleIdentifier == bundleID || $0.bundleURL?.path == id
        || $0.bundleURL?.path.hasPrefix(id + "/") == true
    }
  }
  var groups: Set<String> {
    var code: SecStaticCode?
    var info: CFDictionary?
    guard SecStaticCodeCreateWithPath(url as CFURL, [], &code) == errSecSuccess, let code,
      SecCodeCopySigningInformation(code, SecCSFlags(rawValue: kSecCSSigningInformation), &info)
        == errSecSuccess,
      let entitlements = (info as? [String: Any])?[kSecCodeInfoEntitlementsDict as String]
        as? [String: Any],
      let groups = entitlements["com.apple.security.application-groups"] as? [String]
    else { return [] }
    return Set(groups.map { $0.lowercased() })
  }
  static func installed() -> [Product] {
    var products = [Product]()
    func gather(_ dir: URL, level: Int) {
      guard
        let files = try? fm.contentsOfDirectory(
          at: dir,
          includingPropertiesForKeys: [.isDirectoryKey, .isPackageKey, .isSymbolicLinkKey],
          options: [.skipsHiddenFiles])
      else { return }
      for file in files {
        if file.pathExtension.lowercased() == "app" {
          if let p = try? Product(file) { products.append(p) }
        } else if level < 2,
          let meta = try? file.resourceValues(forKeys: [
            .isDirectoryKey, .isPackageKey, .isSymbolicLinkKey,
          ]),
          meta.isDirectory == true, meta.isSymbolicLink != true, meta.isPackage != true
        {
          gather(file, level: level + 1)
        }
      }
    }
    gather(URL(fileURLWithPath: "/Applications"), level: 0)
    gather(fm.homeDirectoryForCurrentUser.appendingPathComponent("Applications"), level: 0)
    return products.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
  }
}

enum SectionKind: Int, CaseIterable {
  case app, direct, review, temporary, groupData, shared
  var title: String {
    switch self {
    case .app: return "Application"
    case .direct: return "Matching settings and caches"
    case .review: return "Review before including"
    case .temporary: return "Temporary files and system caches"
    case .groupData: return "Shared app data"
    case .shared: return "Shared or system files · Finder only"
    }
  }
}
struct Row: Identifiable {
  let url: URL
  let stamp: Stamp
  let kind: SectionKind
  let reason: String
  var id: String { url.path }
  var suggested: Bool { kind == .app || kind == .direct }
  var locked: Bool { kind == .shared || kind == .groupData }
  func allowed(_ includeShared: Bool) -> Bool { !locked || (includeShared && kind == .groupData) }
}
struct Report {
  let app: Product
  let rows: [Row]
  let skipped: [String]
  func selectable(_ section: SectionKind? = nil, includeShared: Bool = false) -> Set<String> {
    Set(
      rows.filter { $0.allowed(includeShared) && (section == nil || section == $0.kind) }.map(\.id))
  }
  func selecting(
    _ value: Bool, from current: Set<String>, section: SectionKind? = nil,
    includeShared: Bool = false
  ) -> Set<String> {
    let ids = selectable(section, includeShared: includeShared)
    if section == nil { return value ? ids : [] }
    return value ? current.union(ids) : current.subtracting(ids)
  }
}
struct Move {
  let original: URL
  let trashed: URL
  let stamp: Stamp
}
struct Outcome {
  var moved: [Move] = []
  var errors: [String] = []
}

private func plistValues(_ url: URL) -> [String: Any]? {
  guard Stamp(url)?.directory == false,
    let length = try? url.resourceValues(forKeys: [.fileSizeKey]).fileSize, length <= 2_000_000,
    let bytes = try? Data(contentsOf: url)
  else { return nil }
  return try? PropertyListSerialization.propertyList(from: bytes, format: nil) as? [String: Any]
}

struct Footprint {
  var helpers = Set<String>()
  var names: Set<String>
  var sharedIDs = Set<String>()
  var aliases = Set<String>()
  var dotNames = Set<String>()
  let app: Product
  let primary: String
  init(_ app: Product) {
    self.app = app
    primary = app.bundleID.lowercased()
    names = app.names
    let content = app.url.appendingPathComponent("Contents")
    let metadata = plistValues(content.appendingPathComponent("Info.plist"))
    if let privileged = metadata?["SMPrivilegedExecutables"] as? [String: Any] {
      for id in privileged.keys where validID(id) { helpers.insert(id.lowercased()) }
    }
    let vendor = primary.split(separator: ".").prefix(2).joined(separator: ".") + "."
    for part in [
      "Library/LoginItems", "Library/LaunchServices", "Library/SystemExtensions",
      "Library/LaunchAgents", "Library/LaunchDaemons", "Helpers", "XPCServices", "PlugIns",
      "Extensions", "MacOS", "Frameworks",
    ] {
      let dir = content.appendingPathComponent(part)
      guard Stamp(dir)?.directory == true,
        let list = try? fm.contentsOfDirectory(
          at: dir, includingPropertiesForKeys: nil, options: .skipsHiddenFiles)
      else { continue }
      for child in list {
        let ext = child.pathExtension.lowercased()
        if ["app", "appex", "xpc", "systemextension", "plugin"].contains(ext) {
          guard let data = plistValues(child.appendingPathComponent("Contents/Info.plist")),
            let id = data["CFBundleIdentifier"] as? String, validID(id)
          else { continue }
          helpers.insert(id.lowercased())
          if ext == "app" && part == "MacOS" {
            let name = child.deletingPathExtension().lastPathComponent.lowercased()
            if name.count >= 4 && name.hasPrefix(app.name.lowercased() + " ") { names.insert(name) }
          }
        } else if ext == "framework", Stamp(child)?.directory == true {
          for loc in [
            "Resources/Info.plist", "Versions/A/Resources/Info.plist",
            "Versions/B/Resources/Info.plist",
          ] {
            guard
              let id = plistValues(child.appendingPathComponent(loc))?["CFBundleIdentifier"]
                as? String,
              id.lowercased().hasPrefix(vendor), validID(id)
            else { continue }
            sharedIDs.insert(id.lowercased())
            break
          }
        } else if ["MacOS", "Library/LaunchServices", "Helpers"].contains(part) {
          let id = child.lastPathComponent.lowercased()
          if validID(id) && id.hasPrefix(vendor) { helpers.insert(id) }
        } else if ext == "plist", let label = plistValues(child)?["Label"] as? String,
          validID(label)
        {
          helpers.insert(label.lowercased())
        }
      }
    }
    // Known companion tools and historical app IDs are discovery hints, never automatic selections.
    switch primary {
    case "com.docker.docker":
      sharedIDs.formUnion(["group.com.docker", "com.docker.install", "docker-secrets-engine"])
    case "com.loom.desktop.native": sharedIDs.insert("com.loom.desktop")
    case "com.figma.desktop": sharedIDs.insert("com.figma.agent")
    case "net.whatsapp.whatsapp": sharedIDs.insert("group.net.whatsapp.family")
    case "com.openai.codex":
      sharedIDs.formUnion(["com.openai.chat", "com.openai.sky.cuaservice", "chatgpthelper"])
    case "com.anthropic.claudefordesktop":
      sharedIDs.formUnion(["claude-hostloop-plugins", "claude-cli-nodejs"])
    default: break
    }
    let leaf = String(primary.split(separator: ".").last ?? "")
    if leaf.count >= 4
      && ![
        "desktop", "application", "launcher", "client", "helper", "editor", "native", "browser",
        "stable", "service", "electron", "mobile", "player",
      ].contains(leaf)
    {
      aliases.insert(leaf)
    }
    for name in names.union(aliases) where name.count >= 4 {
      let token = name.replacingOccurrences(of: " ", with: "-")
      dotNames.formUnion([
        "." + token, "." + token + ".json", "." + token + ".json.backup", "." + token + "rc",
        "." + token + "-shared",
      ])
    }
  }
  func matchID(_ value: String, _ id: String) -> Bool {
    value == id || value.hasPrefix(id + ".") || value.hasPrefix(id + "-")
      || value.hasPrefix(id + "_")
  }
  func linkedService(_ file: URL) -> Bool {
    guard file.pathExtension == "plist", let info = plistValues(file) else { return false }
    if let label = (info["Label"] as? String)?.lowercased(),
      matchID(label, primary) || helpers.contains(label)
    {
      return true
    }
    let program =
      (info["Program"] as? String) ?? (info["ProgramArguments"] as? [String])?.first ?? ""
    return program.hasPrefix(app.id + "/Contents/")
  }
}

struct ScannerEngine {
  let user, system: URL
  var runtime: [URL] = []
  static let local: ScannerEngine = {
    let tmp = fm.temporaryDirectory.standardizedFileURL
    var roots: [URL] = []
    if tmp.path.hasPrefix("/var/folders/") && tmp.lastPathComponent == "T" {
      roots = [tmp.deletingLastPathComponent().appendingPathComponent("C"), tmp]
    }
    return ScannerEngine(
      user: fm.homeDirectoryForCurrentUser.appendingPathComponent("Library"),
      system: URL(fileURLWithPath: "/Library"), runtime: roots)
  }()
  static let locations = [
    "Application Support", "Caches", "Preferences", "Preferences/ByHost", "Logs", "Containers",
    "Group Containers", "Application Scripts", "Saved Application State", "WebKit", "HTTPStorages",
    "Cookies", "LaunchAgents", "Application Support/CrashReporter", "Logs/DiagnosticReports",
    "Logs/DiagnosticReports/Retired", "Logs/CrashReporter", "Autosave Information",
    "Daemon Containers",
    "Caches/com.apple.nsurlsessiond/Downloads", "Caches/com.apple.nsurlsessiond",
    "Caches/com.apple.helpd",
    "PreferencePanes", "Services", "QuickLook", "Internet Plug-Ins", "Frameworks",
    "Audio/Plug-Ins/Components",
    "Application Support/Google/Chrome/NativeMessagingHosts",
    "Application Support/Mozilla/NativeMessagingHosts",
    "Application Support/com.apple.sharedfilelist/com.apple.LSSharedFileList.ApplicationRecentDocuments",
  ]
  func scan(_ app: Product) -> Report {
    var rows = [Row(url: app.url, stamp: app.stamp, kind: .app, reason: "Selected application")]
    var skipped = [String]()
    let footprint = Footprint(app)
    let bid = footprint.primary
    let groups = app.groups
    let suffixes = [
      ".plist", ".savedstate", ".binarycookies", ".sfl2", ".sfl3", ".sfl4", ".log", ".cookies",
    ]
    let exact = Set([bid] + suffixes.map { bid + $0 })
    let names = Set(footprint.names.flatMap { name in [name] + suffixes.map { name + $0 } })
    let updaterNames = Set(
      footprint.names.flatMap { [$0 + "-updater", $0 + " helper", $0 + ".updater"] })
    let groupNeedle = "." + bid + "."
    let groupTail = "." + bid
    let idTokens = [bid + ".", bid + "-", bid + "_"]
    let extra = runtime.map { ($0, false) }
    let roots: [(URL, Bool)] =
      [(user, false), (system, true), (user.deletingLastPathComponent(), false)] + extra
    for (root, shared) in roots {
      let transient = runtime.contains(root)
      let config = !shared && root.path != user.path
      var locations =
        shared
        ? [
          "Application Support", "Caches", "Preferences", "Logs", "LaunchAgents", "LaunchDaemons",
          "PrivilegedHelperTools", "PreferencePanes", "Frameworks", "QuickLook", "Extensions",
          "SystemExtensions", "Internet Plug-Ins", "Audio/Plug-Ins/Components",
          "Logs/DiagnosticReports", "Logs/DiagnosticReports/Retired",
          "Application Support/Google/Chrome/NativeMessagingHosts",
          "Application Support/Mozilla/NativeMessagingHosts",
        ] : Self.locations
      if config {
        locations =
          transient
          ? [""] : ["", ".config", ".cache", ".local/share", ".local/state", ".local/bin"]
      }
      // Some apps store a product directory below a vendor (for example, Google/Chrome).
      let parts = bid.split(separator: ".")
      var nestedNames = Set<String>()
      if !config && parts.count >= 3 {
        let vendor = String(parts[1])
        if vendor.count >= 3 && !names.contains(vendor) {
          nestedNames = Set(
            app.names.filter { $0.hasPrefix(vendor + " ") }.map {
              String($0.dropFirst(vendor.count + 1))
            })
          for parent in ["Application Support", "Caches", "Logs"] {
            let dir = root.appendingPathComponent(parent)
            if Stamp(dir)?.directory == true,
              let vendorDir = (try? fm.contentsOfDirectory(atPath: dir.path))?.first(where: {
                $0.lowercased() == vendor
              })
            {
              locations.append(parent + "/" + vendorDir)
            }
          }
        }
      }
      for location in locations {
        let dir = location.isEmpty ? root : root.appendingPathComponent(location)
        guard let token = Stamp(dir), token.directory else {
          var s = stat()
          if lstat(dir.path, &s) == 0 || errno != ENOENT { skipped.append(dir.path) }
          continue
        }
        let files: [String]
        do { files = try fm.contentsOfDirectory(atPath: dir.path) } catch {
          skipped.append(dir.path)
          continue
        }
        let home = config && !transient && location.isEmpty
        let services = location == "LaunchAgents" || location == "LaunchDaemons"
        let crashFolder =
          location.contains("DiagnosticReports") || location.hasSuffix("CrashReporter") || transient
        let vendorFolder = location.lowercased().hasSuffix("/" + String(parts[1]))
        for entry in files {
          let raw = entry.lowercased()
          if home && !footprint.dotNames.contains(raw) { continue }
          var key = raw.hasPrefix(".") ? String(raw.dropFirst()) : raw
          if transient && key.hasPrefix("com.apple.webkit."), let plus = key.lastIndex(of: "+") {
            key = String(key[key.index(after: plus)...])
          }
          let isExact = exact.contains(key)
          let related = key == bid || idTokens.contains { key.hasPrefix($0) }
          let groupMatch =
            groups.contains(key) || key.hasSuffix(groupTail) || key.contains(groupNeedle)
          let isGroup = location == "Group Containers" || key.hasPrefix("group.") || groupMatch
          let named = names.contains(key) || (vendorFolder && nestedNames.contains(key))
          let crash =
            crashFolder
            && footprint.names.contains(where: {
              key.hasPrefix($0 + "_") || key.hasPrefix($0 + "-") || key == $0 + ".crash.txt"
            })
          let updater = updaterNames.contains(key)
          let helper = footprint.helpers.contains { footprint.matchID(key, $0) }
          let companion = !related && footprint.sharedIDs.contains { footprint.matchID(key, $0) }
          let service = services && footprint.linkedService(dir.appendingPathComponent(entry))
          guard
            home || isExact || related || named || crash || groupMatch || helper || companion
              || service || updater
          else { continue }
          let file = dir.appendingPathComponent(entry)
          guard let item = Stamp(file), !app.id.hasPrefix(file.path + "/"), file.path != app.id,
            !Bundle.main.bundleURL.path.hasPrefix(file.path + "/")
          else {
            skipped.append(file.path)
            continue
          }
          let kind: SectionKind
          let reason: String
          if !shared && !config
            && ((isGroup && ["Group Containers", "Application Scripts"].contains(location))
              || (companion
                && [
                  "Caches", "Preferences", "HTTPStorages", "WebKit", "Application Support", "Logs",
                ].contains(location)))
            && file.pathExtension.lowercased() != "app"
          {
            kind = .groupData
            reason =
              isGroup
              ? "Shared container or scripts. Other apps may rely on this data."
              : "Companion or earlier version. This may still be in use."
          } else if shared || isGroup || home || companion || location == ".local/bin"
            || file.pathExtension.lowercased() == "app"
          {
            kind = .shared
            reason =
              home
              ? "Hidden home data may include credentials, projects or models."
              : (isGroup
                ? "App group data can be shared across products."
                : (companion
                  ? "Related component or previous version. Other apps may rely on it."
                  : "System-wide item or service. Check the developer’s uninstaller."))
          } else if transient {
            kind = .temporary
            reason = "User cache or temporary item"
          } else if !raw.hasPrefix(".") && isExact
            && ["Caches", "Logs", "Preferences", "Saved Application State"].contains(location)
          {
            kind = .direct
            reason = "Exact bundle identifier"
          } else {
            kind = .review
            reason =
              service
              ? "Launch service points to this app."
              : helper && !isExact
                ? "Matches a bundled helper or extension."
                : isExact
                  ? "App data may include documents, profiles, or sign-ins."
                  : (named || crash
                    ? "Name match only. Check the contents in Finder."
                    : "Related identifier. May belong to another app.")
          }
          rows.append(Row(url: file, stamp: item, kind: kind, reason: reason))
        }
      }
    }
    // Never offer overlapping parent and child entries in a single removal.
    let paths = Set(rows.map(\.id))
    rows.removeAll { row in
      var parent = row.url.deletingLastPathComponent()
      while parent.path != "/" && !parent.path.isEmpty {
        if paths.contains(parent.path) { return true }
        parent = parent.deletingLastPathComponent()
      }
      return false
    }
    rows.sort {
      $0.kind == $1.kind
        ? $0.id.localizedStandardCompare($1.id) == .orderedAscending
        : $0.kind.rawValue < $1.kind.rawValue
    }
    return Report(app: app, rows: rows, skipped: skipped)
  }

  func remove(_ report: Report, selected: Set<String>, includeShared: Bool = false) -> Outcome {
    let app = report.app
    var result = Outcome()
    func failure(_ message: String) -> Outcome { Outcome(errors: [message]) }
    guard !selected.isEmpty, let current = try? Product(app.url), current.stamp == app.stamp,
      current.bundleID == app.bundleID
    else { return failure("The app changed or is missing. Scan again.") }
    guard !current.running else {
      return failure("Quit \(app.name) and its helpers, then try again.")
    }
    let chosen = report.rows.filter { selected.contains($0.id) }
    let allowed = scan(current).rows.filter { $0.allowed(includeShared) }
    guard chosen.count == selected.count,
      chosen.allSatisfy({ old in
        old.allowed(includeShared)
          && allowed.contains { $0.id == old.id && $0.stamp == old.stamp && $0.kind == old.kind }
      })
    else { return failure("A selected item changed or is protected. Nothing moved. Scan again.") }
    // Move the application first so a permission failure never strips an installed app of its data.
    for row in chosen {
      do {
        guard Stamp(row.url) == row.stamp else { throw Problem("Item changed since scanning.") }
        var dest: NSURL?
        try fm.trashItem(at: row.url, resultingItemURL: &dest)
        guard let trashed = dest as URL? else {
          throw Problem("Moved to Trash. Restore this item manually in Finder.")
        }
        result.moved.append(Move(original: row.url, trashed: trashed, stamp: row.stamp))
      } catch {
        result.errors.append(row.id + " — " + error.localizedDescription)
        if row.kind == .app { break }
      }
    }
    return result
  }
}

func restore(_ moves: [Move]) -> Outcome {
  var remainder = Outcome()
  for move in moves.reversed() {
    do {
      guard Stamp(move.trashed) == move.stamp, !fm.fileExists(atPath: move.original.path),
        move.original.deletingLastPathComponent().resolvingSymlinksInPath().path
          == move.original.deletingLastPathComponent().standardizedFileURL.path
      else {
        throw Problem(
          "The original location is occupied or the item in Trash changed. Check Finder.")
      }
      try fm.moveItem(at: move.trashed, to: move.original)
    } catch {
      remainder.errors.append(move.original.path + " — " + error.localizedDescription)
      remainder.moved.append(move)
    }
  }
  return remainder
}

// Give up on very large or inaccessible trees rather than hold up the review.
func estimate(_ url: URL) -> Int64? {
  guard let stamp = Stamp(url) else { return nil }
  if !stamp.directory {
    return (try? url.resourceValues(forKeys: [.fileSizeKey]).fileSize).map(Int64.init)
  }
  let keys: Set<URLResourceKey> = [.isRegularFileKey, .fileSizeKey, .isSymbolicLinkKey]
  var readable = true
  let deadline = ProcessInfo.processInfo.systemUptime + 2.5
  guard
    let it = fm.enumerator(
      at: url, includingPropertiesForKeys: Array(keys), options: [],
      errorHandler: { _, _ in
        readable = false
        return false
      })
  else { return nil }
  var total: Int64 = 0
  for case let file as URL in it {
    if Task.isCancelled || ProcessInfo.processInfo.systemUptime > deadline { return nil }
    guard let info = try? file.resourceValues(forKeys: keys) else { return nil }
    if info.isSymbolicLink == true {
      it.skipDescendants()
      continue
    }
    if info.isRegularFile == true { total += Int64(info.fileSize ?? 0) }
  }
  return readable ? total : nil
}

enum IndexedSearch {
  static func find(_ report: Report) throws -> [URL] {
    // Only literal, validated terms go into Spotlight. No shell, user scripts, or file content queries.
    let app = report.app
    let names = app.names.filter {
      $0.count >= 4 && $0.count <= 80
        && $0.range(of: #"^[\p{L}\p{N} ._-]+$"#, options: .regularExpression) != nil
    }
    var terms = ["kMDItemFSName == \"\(app.bundleID)*\"c"]
    for name in names.sorted() {
      terms.append("kMDItemFSName == \"\(name)\"c")
      terms.append("kMDItemFSName == \"\(name).*\"c")
    }
    let process = Process()
    let pipe = Pipe()
    process.executableURL = URL(fileURLWithPath: "/usr/bin/mdfind")
    process.arguments = ["-0", "-onlyin", "/", terms.joined(separator: " || ")]
    process.standardOutput = pipe
    process.standardError = FileHandle.nullDevice
    try process.run()
    let data = pipe.fileHandleForReading.readDataToEndOfFile()
    process.waitUntilExit()
    guard process.terminationStatus == 0 else {
      throw Problem("Spotlight is unavailable. The standard scan is still available.")
    }
    return filter(
      data.split(separator: 0).compactMap { String(data: $0, encoding: .utf8) }, report: report)
  }
  static func filter(_ paths: [String], report: Report) -> [URL] {
    let id = report.app.bundleID.lowercased()
    let names = report.app.names
    var seen = Set(report.rows.map(\.id))
    var results = [URL]()
    for path in Set(paths).sorted() where path.hasPrefix("/") {
      let url = URL(fileURLWithPath: path, isDirectory: false)
      let key = url.lastPathComponent.lowercased()
      guard
        key == id || key.hasPrefix(id + ".") || key.hasPrefix(id + "-") || key.hasPrefix(id + "_")
          || names.contains(where: { key == $0 || key.hasPrefix($0 + ".") })
      else { continue }
      guard !path.hasPrefix("/Volumes/"), !path.hasPrefix("/System/"),
        !path.hasPrefix("/private/var/"),
        !url.pathComponents.contains(".Trash"), !url.pathComponents.contains(".Trashes"),
        !url.deletingLastPathComponent().pathComponents.contains(where: {
          $0.lowercased().hasSuffix(".app")
        })
      else { continue }
      var parent = path
      while !seen.contains(parent) && parent != "/" {
        parent = (parent as NSString).deletingLastPathComponent
      }
      guard parent == "/" else { continue }
      seen.insert(path)
      results.append(url)
    }
    return results
  }
}

enum UsageOrder: String, CaseIterable {
  case alphabetical = "Name"
  case newest = "Recent first"
  case oldest = "Oldest first"
  func precedes(_ left: Date?, _ right: Date?) -> Bool {
    guard self != .alphabetical, let left else { return false }
    guard let right else { return true }
    return self == .oldest ? left < right : left > right
  }
}

enum FileCategory: String, CaseIterable {
  case app = "Application"
  case data = "App data"
  case containers = "Containers"
  case preferences = "Preferences"
  case cache = "Caches"
  case saved = "Saved state"
  case logs = "Logs"
  case service = "Startup items"
  case temporary = "Temporary files"
  case group = "Shared data"
  case system = "Finder only"
  static func of(_ row: Row) -> FileCategory {
    switch row.kind {
    case .app: return .app
    case .groupData: return .group
    case .shared: return .system
    case .temporary:
      return row.url.deletingLastPathComponent().lastPathComponent == "C" ? .cache : .temporary
    default: break
    }
    let parts = Set(row.url.pathComponents)
    if !parts.isDisjoint(with: ["Containers", "Daemon Containers", "Application Scripts"]) {
      return .containers
    }
    if parts.contains("Preferences") { return .preferences }
    if !parts.isDisjoint(with: ["Caches", ".cache"]) { return .cache }
    if !parts.isDisjoint(with: [
      "Saved Application State", "com.apple.sharedfilelist", "Autosave Information",
    ]) {
      return .saved
    }
    if !parts.isDisjoint(with: ["Logs", "CrashReporter"]) { return .logs }
    if parts.contains("LaunchAgents") { return .service }
    return .data
  }
  var style: (String, Color) {
    switch self {
    case .app: return ("app.fill", .blue)
    case .data: return ("folder.fill", .indigo)
    case .containers: return ("shippingbox.fill", .brown)
    case .preferences: return ("slider.horizontal.3", .gray)
    case .cache: return ("bolt.fill", .orange)
    case .saved: return ("clock.arrow.circlepath", .teal)
    case .logs: return ("text.alignleft", .green)
    case .service: return ("power", .red)
    case .temporary: return ("hourglass", .cyan)
    case .group: return ("person.2.fill", .purple)
    case .system: return ("lock.fill", .secondary)
    }
  }
}
