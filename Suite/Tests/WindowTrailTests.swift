import CoreGraphics
import Foundation

private final class FixtureWindow: ControllableWindow {
  var bounds: CGRect
  var minimum: CGFloat = 0
  var decline = false
  init(_ frame: CGRect) { bounds = frame }
  static func == (lhs: FixtureWindow, rhs: FixtureWindow) -> Bool { lhs === rhs }
  func frame() -> CGRect? { bounds }
  func writable(_ name: String) -> Bool { true }
  func move(to frame: CGRect, resize: Bool) -> Bool {
    if decline { return false }
    bounds = frame
    bounds.size.width = max(minimum, frame.width)
    return true
  }
}

@main
struct WindowTrailTests {
  @MainActor static func main() {
    // AX coordinates start at the primary screen's top edge, even on a taller display.
    let left = WindowGeometry.accessibleFrame(
      CGRect(x: -1440, y: 100, width: 1440, height: 950), primaryHeight: 900)
    precondition(left == CGRect(x: -1440, y: -150, width: 1440, height: 950))
    let main = CGRect(x: 0, y: 25, width: 1001, height: 801)
    let straddling = CGRect(x: -320, y: 100, width: 350, height: 500)
    precondition(WindowGeometry.display(for: straddling, in: [main, left]) == left)
    precondition(WindowGeometry.display(for: straddling, in: []) == nil)
    let detached = CGRect(x: -2400, y: 70, width: 100, height: 100)
    precondition(WindowGeometry.display(for: detached, in: [main, left]) == left)

    precondition(
      WindowLayout.topRight.frame(in: left, current: straddling)
        == CGRect(x: -720, y: -150, width: 720, height: 475))
    precondition(
      WindowLayout.bottomLeft.frame(in: left, current: straddling)
        == CGRect(x: -1440, y: 325, width: 720, height: 475))
    precondition(
      WindowLayout.center.frame(in: left, current: straddling)
        == CGRect(x: -895, y: 75, width: 350, height: 500))
    precondition(WindowLayout.maximize.frame(in: main, current: straddling) == main)
    precondition(WindowLayout.center.frame(in: main, current: left) == main)
    for layouts: [WindowLayout] in [[.left, .right], [.firstThird, .middleThird, .lastThird]] {
      let frames = layouts.map { $0.frame(in: main, current: straddling) }
      precondition(frames.first!.minX == 0 && frames.last!.maxX == 1001)
      for (a, b) in zip(frames, frames.dropFirst()) {
        precondition(a.maxX == b.minX && a.height == main.height && b.height == main.height)
      }
    }
    for layout in WindowLayout.allCases {
      precondition(main.contains(layout.frame(in: main, current: straddling)))
    }

    // Two windows of one app must never consume each other's undo target.
    var history = WindowHistory<Int>()
    history.save(main, for: 10)
    history.save(left, for: 11)
    precondition(history.frame(for: 10) == main && history.frame(for: 12) == nil)
    history.save(straddling, for: 10)
    precondition(history.frame(for: 10) == straddling)
    history.remove(10)
    precondition(history.frame(for: 10) == nil && history.frame(for: 11) == left)
    for id in 12...61 { history.save(main, for: id) }
    precondition(history.frame(for: 11) == nil && history.frame(for: 12) == main)

    // Confirm a failed or constrained restore leaves the original target available.
    var session = WindowSession<FixtureWindow>()
    let first = FixtureWindow(straddling)
    let other = FixtureWindow(straddling)
    let screens = [main, left]
    precondition(session.apply(.maximize, to: first, screens: screens) == nil)
    precondition(first.bounds == left)
    precondition(session.apply(nil, to: other, screens: screens) != nil)
    precondition(other.bounds == straddling)
    first.decline = true
    precondition(session.apply(nil, to: first, screens: screens) != nil)
    first.decline = false
    first.minimum = 450
    precondition(session.apply(nil, to: first, screens: screens) != nil)
    first.minimum = 0
    precondition(session.apply(nil, to: first, screens: screens) == nil)
    precondition(first.bounds == straddling)
    precondition(session.apply(nil, to: first, screens: screens) != nil)
    let detachedTarget = FixtureWindow(left)
    precondition(session.apply(.right, to: detachedTarget, screens: screens) == nil)
    precondition(session.apply(nil, to: detachedTarget, screens: [main]) != nil)
    precondition(session.apply(nil, to: detachedTarget, screens: screens) == nil)
    precondition(detachedTarget.bounds == left)

    let suite = "WindowTrail.tests." + UUID().uuidString
    let defaults = UserDefaults(suiteName: suite)!
    defer { defaults.removePersistentDomain(forName: suite) }
    let model = WindowModel(defaults: defaults)
    precondition(model.handle("windowtrail_status", [:])["enabled"] as? Bool == false)
    precondition(model.handle("windowtrail_apply", ["layout": "left"])["error"] != nil)
    precondition(model.handle("windowtrail_undo", [:])["error"] != nil)
    precondition(model.handle("windowtrail_apply", ["layout": "random"])["error"] != nil)
    precondition(model.handle("windowtrail_settings", ["enabled": true])["error"] != nil)
    precondition(!model.enabled)
    precondition(model.handle("windowtrail_apply", ["layout": "undo"])["error"] != nil)
    precondition(model.handle("windowtrail_settings", ["key": "C"])["error"] != nil)
    precondition(
      model.handle("windowtrail_settings", ["layout": "left", "key": 9])["error"] != nil)
    precondition(model.handle("windowtrail_settings", ["modifiers": "none"])["error"] != nil)
    precondition(
      model.handle("windowtrail_settings", ["modifiers": "controlOption"])["error"] == nil)
    precondition(WindowModel(defaults: defaults).modifiers == .controlOption)
    precondition(
      model.handle(
        "windowtrail_settings", ["layout": "right", "key": "←", "modifiers": "optionCommand"])[
          "error"] != nil)
    precondition(model.modifiers == .controlOption && model.keys["right"] == "→")
    precondition(
      model.handle("windowtrail_settings", ["layout": "left", "key": "A"])["error"] == nil)
    precondition(WindowModel(defaults: defaults).keys["left"] == "A")
    precondition(
      model.handle("windowtrail_settings", ["layout": "undo", "key": "off"])["error"] == nil)
    precondition(model.keys["undo"] == "off")
    precondition(
      (model.handle("windowtrail_layouts", [:])["layouts"] as? [[String: String]])?.count == 13)
    print("WindowTrail geometry, per-window restore, shortcut settings and off switch passed")
  }
}
