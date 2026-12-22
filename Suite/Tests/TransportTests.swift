import Foundation

let utilityTools = [
  UtilityTool(
    "bentobar_fixture", "Exercise a typed command.", ["amount": "integer", "flag": "boolean"],
    required: ["amount"])
]
@main struct TestTransport {
  @MainActor static func main() async {
    let path = "/tmp/test-trail-\(UUID().uuidString)/control.sock"
    setenv("BENTOCLEAN_TEST_SOCKET", path, 1)
    defer {
      try? FileManager.default.removeItem(atPath: (path as NSString).deletingLastPathComponent)
    }
    let agent = SuiteAgent()
    let tool = utilityTools[0]
    precondition(tool.accepts(["amount": 2, "flag": true]))
    for bad: Object in [
      [:], ["amount": true], ["amount": 2.25], ["amount": 2, "flag": 1],
      ["amount": 1, "other": "x"],
    ] {
      precondition(!tool.accepts(bad))
    }
    func invoke(_ name: String) async -> Object? {
      await Task.detached { Channel.call(["name": name, "arguments": ["amount": 2]]) }.value
    }
    agent.handler = { _, args in ["count": args["amount"]!] }
    let off = await invoke(tool.name)
    precondition(off == nil)
    agent.start()
    precondition(agent.enabled)
    let yes = await invoke(tool.name)
    precondition(yes?["count"] as? Int == 2)
    let unknown = await invoke("another_command")
    precondition(unknown?["error"] != nil)
    agent.stop()
    let stopped = await invoke(tool.name)
    precondition(stopped == nil && !agent.enabled)
    print("PASS — independent session, schema validation, unknown command, disconnect")
  }
}
