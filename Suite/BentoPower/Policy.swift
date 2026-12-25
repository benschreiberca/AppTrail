import Foundation

enum Profile: String, CaseIterable {
  case server = "Home server"
  case headless = "Headless Mac"
  case desk = "At my desk"
  case everyday = "Everyday"
  case travel = "Travel"
  var icon: String {
    switch self {
    case .server: return "server.rack"
    case .headless: return "network"
    case .desk: return "display"
    case .everyday: return "laptopcomputer"
    case .travel: return "airplane"
    }
  }
  var detail: String {
    switch self {
    case .server: return "Always plugged in"
    case .headless: return "Remote access"
    case .desk: return "External display"
    case .everyday: return "Mixed use"
    case .travel: return "Longer runtime"
    }
  }
  var guidance: String {
    switch self {
    case .server:
      return
        "Keep the vents clear. Test network access and safe shutdown on power loss before leaving the server unattended."
    case .headless:
      return
        "Without a display, leave the lid open. Test remote access after idle and restart. The screen can sleep independently."
    case .desk:
      return
        "For closed-display use, connect power, a display, a keyboard and a pointing device. Check that the Mac wakes."
    case .everyday:
      return
        "Let the display sleep when idle. Recharge when convenient. There’s no need to run the battery flat."
    case .travel:
      return
        "Allow a full charge before departure. Use Low Power Mode if available. No keep-awake request is held."
    }
  }
  var allowsHold: Bool { self == .server || self == .headless || self == .desk }
}

struct Reading {
  var charge: Int?
  var ac: Bool?
  var charging = false
  var cycles: Int?
  var health: Int?
  var estimated = false
  var condition: String?
  var thermal = "Unknown"
  var supportsLimit = false
  var model = "Unknown Mac"
  var power: String {
    guard let ac = ac else { return "Power unknown" }
    if !ac { return "On battery" }
    if charging { return "Charging on AC" }
    return charge == 100 ? "Fully charged on AC" : "On AC · Not charging"
  }
  var needsService: Bool {
    guard let status = condition?.lowercased() else { return false }
    return ["service", "replace", "poor", "bad", "failure", "check battery"].contains {
      status.contains($0)
    }
  }
  var heatRisk: Bool { thermal == "Serious" || thermal == "Critical" }
  func canHold(_ profile: Profile) -> Bool {
    profile.allowsHold && charge != nil && ac == true && !needsService
      && (thermal == "Nominal" || thermal == "Fair")
  }
  static func percent(_ n: Int, _ d: Int) -> Int? {
    guard d > 0, n >= 0, n <= d else { return nil }
    return Int((Double(n) / Double(d) * 100).rounded())
  }
  func advice(_ profile: Profile) -> String {
    if needsService {
      return "macOS reports a battery issue. Arrange service before relying on this Mac unattended."
    }
    if heatRisk {
      return
        "Reduce the workload and improve ventilation. BentoPower has released idle sleep control."
    }
    if charge == nil {
      return "No battery reading available. Check the power source before applying a profile."
    }
    if profile == .travel { return "Charge to full before leaving if you need the extra runtime." }
    if profile == .everyday {
      return "Use Optimized Battery Charging if available. Let macOS learn your daily routine."
    }
    if supportsLimit {
      return
        "Consider an 80% limit in Battery settings if you rarely unplug. Verify the chosen limit there."
    }
    return
      "Use Optimized Battery Charging if offered. This Mac has no Apple setting for a fixed 70% ceiling."
  }
}

struct History: Codable {
  struct Sample: Codable {
    let time: Date
    let percent: Int
    let ac: Bool
  }
  var values: [Sample] = []
  mutating func add(_ percent: Int, _ ac: Bool, _ now: Date) {
    values.removeAll { now.timeIntervalSince($0.time) > 86400 || $0.time > now }
    if let last = values.last, now.timeIntervalSince(last.time) < 300 && last.ac == ac { return }
    values.append(.init(time: now, percent: percent, ac: ac))
    if values.count > 576 { values.removeFirst(values.count - 576) }
  }
}
