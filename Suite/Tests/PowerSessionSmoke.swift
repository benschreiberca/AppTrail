// Optional AC-only integration check. No persistent change to Mac power settings.
import AppKit
import Foundation

@main struct SessionSmoke {
  @MainActor static func main() throws {
    _ = NSApplication.shared
    let model = PowerModel()
    model.monitor()
    let limit = Date().addingTimeInterval(12)
    while model.loading && Date() < limit {
      RunLoop.main.run(until: Date().addingTimeInterval(0.05))
    }
    guard model.reading.canHold(.server) else {
      print("SKIP • connect external power and check battery and thermal status")
      exit(2)
    }
    defer { model.stopSession() }
    func checkOS(_ kind: String?) throws {
      let p = Process()
      let output = Pipe()
      p.executableURL = URL(fileURLWithPath: "/usr/bin/pmset")
      p.arguments = ["-g", "assertions"]
      p.standardOutput = output
      try p.run()
      let raw = String(decoding: output.fileHandleForReading.readDataToEndOfFile(), as: UTF8.self)
      p.waitUntilExit()
      precondition(p.terminationStatus == 0)
      let lines = raw.split(separator: "\n").filter {
        $0.contains("pid \(getpid())(") && $0.contains("BentoPower")
      }
      if let kind {
        precondition(lines.count == 1 && lines[0].contains(kind), "Expected \(kind)")
      } else {
        precondition(lines.isEmpty, "A sleep request was not released")
      }
    }
    try checkOS(nil)
    model.startSession(AwakeConfig(mode: .until, until: Date().addingTimeInterval(1.5)))
    precondition(model.awake)
    try checkOS("PreventUserIdleSystemSleep")
    RunLoop.main.run(until: Date().addingTimeInterval(2.0))
    precondition(!model.awake && model.session == nil)
    try checkOS(nil)
    model.startSession(AwakeConfig(mode: .timer, minutes: 1, displayOn: true))
    let initial = model.session!.deadline!
    try checkOS("PreventUserIdleDisplaySleep")
    model.extendSession()
    precondition(model.session?.deadline == initial.addingTimeInterval(900))
    precondition(model.session?.config.minutes == 16)
    let status = model.handle("bentopower_status", [:])
    precondition(status["displayHold"] as? Bool == true && status["idleHold"] as? Bool == true)
    model.stopSession()
    try checkOS(nil)
    var config = AwakeConfig(
      mode: .automatic, appID: "local.bento.test.notinstalled", trigger: .app)
    model.startSession(config)
    precondition(!model.awake && model.session != nil)
    try checkOS(nil)
    model.stopSession()
    config.trigger = .power
    model.startSession(config)
    try checkOS("PreventUserIdleSystemSleep")
    model.stopSession()
    try checkOS(nil)
    print(
      "PASS macOS verified system and display requests, timed release, extension, waiting, AC automation and final release"
    )
  }
}
