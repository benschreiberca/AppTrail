import Foundation

@main struct AgentTests {
  @MainActor static func main() async throws {
    let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    let path = "/tmp/at-" + UUID().uuidString.prefix(10) + "/control.sock"
    setenv("BENTOCLEAN_TEST_SOCKET", path, 1)
    let folder = (path as NSString).deletingLastPathComponent
    defer {
      try? FileManager.default.removeItem(atPath: folder)
      try? FileManager.default.removeItem(at: dir)
    }
    let contents = dir.appendingPathComponent("Trial.app/Contents")
    let bin = contents.appendingPathComponent("MacOS")
    let fm = FileManager.default
    try fm.createDirectory(at: bin, withIntermediateDirectories: true)
    let plist = [
      "CFBundleIdentifier": "test.bentoclean.fixture", "CFBundleExecutable": "Trial",
      "CFBundlePackageType": "APPL",
    ]
    try PropertyListSerialization.data(fromPropertyList: plist, format: .binary, options: 0).write(
      to: contents.appendingPathComponent("Info.plist"))
    let exe = bin.appendingPathComponent("Trial")
    try Data("placeholder".utf8).write(to: exe)
    try fm.setAttributes([.posixPermissions: 0o755], ofItemAtPath: exe.path)
    let product = try Product(contents.deletingLastPathComponent())
    let model = Session()
    model.products = [product]
    let scanner = ScannerEngine(
      user: dir.appendingPathComponent("Library"), system: dir.appendingPathComponent("Shared"))
    model.report = scanner.scan(product)
    func invoke(_ name: String, _ args: Object = [:]) async -> Object? {
      await Task.detached { Channel.call(["name": "bentoclean_" + name, "arguments": args]) }.value
    }
    let off = await invoke("apps")
    precondition(off == nil)
    model.setAgent(true)
    precondition(model.agentEnabled)
    let inventory = await invoke("apps")
    precondition(
      (inventory?["apps"] as? [Object])?.first?["bundleID"] as? String == product.bundleID)
    let status = await invoke("status")
    let id = status?["reviewID"] as! String
    let stale = await invoke("select", ["reviewID": "wrong", "selection": "all"])
    precondition(stale?["error"] != nil && model.selected.isEmpty)
    let selection = await invoke("select", ["reviewID": id, "selection": "all"])
    precondition(selection?["selectedCount"] as? Int == 1 && model.selected == [product.id])
    model.confirmation = true
    let blocked = await invoke("select", ["reviewID": id, "selection": "none"])
    precondition(blocked?["error"] != nil && model.selected == [product.id])
    model.confirmation = false
    let invalid = await invoke("select", ["reviewID": id, "selection": "-1"])
    precondition(invalid?["error"] != nil && model.selected == [product.id])
    let noDirect = await invoke("trash")
    precondition(noDirect?["error"] != nil && fm.fileExists(atPath: product.id))
    model.setAgent(false)
    let disconnected = await invoke("status")
    precondition(disconnected == nil && !model.agentEnabled)
    print(
      "PASS — real local agent session, inventory, stale reviews, confirmation lock, invalid selection, no direct trash and disconnect"
    )
  }
}
