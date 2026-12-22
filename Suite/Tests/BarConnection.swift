import Foundation

// Run with the testing transport only. Never touch the user's BentoBar data or menu.
@main struct BarConnection {
  @MainActor static func main() async throws {
    let path = "/tmp/bento-test-\(UUID().uuidString)/control.sock"
    setenv("BENTOCLEAN_TEST_SOCKET", path, 1)
    precondition(Channel.path == path)
    defer {
      try? FileManager.default.removeItem(atPath: (path as NSString).deletingLastPathComponent)
    }
    let context = BarModel(apps: [
      BarApp(id: "test.synthetic", name: "Demo", url: URL(fileURLWithPath: "/demo.app"))
    ])
    let agent = SuiteAgent()
    agent.handler = { context.handle($0, $1) }
    agent.start()
    precondition(agent.enabled)
    defer { agent.stop() }
    let status = try await Task.detached {
      let test = Process()
      test.executableURL = URL(fileURLWithPath: "/usr/bin/env")
      test.arguments = ["python3", "Suite/Tests/check-bar-connection.py"]
      try test.run()
      test.waitUntilExit()
      return test.terminationStatus
    }.value
    precondition(status == 0 && context.state.groups.isEmpty && context.state.style == .icons)
    print("PASS — BentoBar MCP stdio to private socket and back, all nine tools")
  }
}
