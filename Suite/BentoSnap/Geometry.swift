import CoreGraphics
import Foundation

enum WindowGeometry {
  static func accessibleFrame(_ frame: CGRect, primaryHeight: CGFloat) -> CGRect {
    CGRect(x: frame.minX, y: primaryHeight - frame.maxY, width: frame.width, height: frame.height)
  }

  static func display(for window: CGRect, in screens: [CGRect]) -> CGRect? {
    func score(_ screen: CGRect) -> CGFloat {
      let overlap = window.intersection(screen)
      if !overlap.isEmpty { return overlap.width * overlap.height }
      // Recover windows left outside the desktop after a display was unplugged.
      let dx = max(0, screen.minX - window.midX, window.midX - screen.maxX)
      let dy = max(0, screen.minY - window.midY, window.midY - screen.maxY)
      return -hypot(dx, dy)
    }
    return screens.max { score($0) < score($1) }
  }
}

enum WindowLayout: String, CaseIterable {
  case left, right, top, bottom, topLeft, topRight, bottomLeft, bottomRight
  case firstThird, middleThird, lastThird, maximize, center

  var title: String {
    switch self {
    case .left: "Left half"
    case .right: "Right half"
    case .top: "Top half"
    case .bottom: "Bottom half"
    case .topLeft: "Top left"
    case .topRight: "Top right"
    case .bottomLeft: "Bottom left"
    case .bottomRight: "Bottom right"
    case .firstThird: "Left third"
    case .middleThird: "Middle third"
    case .lastThird: "Right third"
    case .maximize: "Maximize"
    case .center: "Center"
    }
  }

  func frame(in screen: CGRect, current: CGRect) -> CGRect {
    // Round shared edges once so neighbouring tiles meet on odd-sized displays.
    let x = screen.minX + (screen.width / 2).rounded()
    let y = screen.minY + (screen.height / 2).rounded()
    let first = screen.minX + (screen.width / 3).rounded()
    let second = screen.minX + (2 * screen.width / 3).rounded()
    var x0 = screen.minX
    var x1 = screen.maxX
    var y0 = screen.minY
    var y1 = screen.maxY
    switch self {
    case .left, .topLeft, .bottomLeft: x1 = x
    case .right, .topRight, .bottomRight: x0 = x
    case .firstThird: x1 = first
    case .middleThird:
      x0 = first
      x1 = second
    case .lastThird: x0 = second
    case .center:
      let w = min(screen.width, current.width)
      let h = min(screen.height, current.height)
      return CGRect(
        x: screen.minX + ((screen.width - w) / 2).rounded(),
        y: screen.minY + ((screen.height - h) / 2).rounded(), width: w, height: h)
    default: break
    }
    switch self {
    case .top, .topLeft, .topRight: y1 = y
    case .bottom, .bottomLeft, .bottomRight: y0 = y
    default: break
    }
    return CGRect(x: x0, y: y0, width: x1 - x0, height: y1 - y0)
  }
}

struct WindowHistory<Target: Equatable> {
  private var records: [(Target, CGRect)] = []

  mutating func save(_ frame: CGRect, for target: Target) {
    remove(target)
    records.append((target, frame))
    if records.count > 50 { records.removeFirst() }
  }

  func frame(for target: Target) -> CGRect? { records.first { $0.0 == target }?.1 }
  mutating func remove(_ target: Target) { records.removeAll { $0.0 == target } }
}
