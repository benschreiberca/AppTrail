// Render the app's local vector artwork at every Finder icon resolution.
import AppKit

func rgb(_ v: Int) -> NSColor {
  NSColor(
    srgbRed: CGFloat((v >> 16) & 255) / 255, green: CGFloat((v >> 8) & 255) / 255,
    blue: CGFloat(v & 255) / 255, alpha: 1)
}
func gradient(_ shape: NSBezierPath, _ top: Int, _ bottom: Int) {
  NSGradient(starting: rgb(top), ending: rgb(bottom))!.draw(in: shape, angle: -90)
}
func shadow(_ y: CGFloat, _ blur: CGFloat, _ a: CGFloat) {
  let s = NSShadow()
  s.shadowOffset = NSSize(width: 0, height: y)
  s.shadowBlurRadius = blur
  s.shadowColor = rgb(0x001736).withAlphaComponent(a)
  s.set()
}
func render() {
  func rounded(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ r: CGFloat) -> NSBezierPath
  {
    NSBezierPath(roundedRect: NSRect(x: x, y: y, width: w, height: h), xRadius: r, yRadius: r)
  }
  let base = rounded(100, 100, 824, 824, 191)
  NSGraphicsContext.saveGraphicsState()
  shadow(-16, 22, 0.32)
  rgb(0x103566).setFill()
  base.fill()
  NSGraphicsContext.restoreGraphicsState()
  gradient(base, 0x2566b5, 0x0a1d46)
  NSColor.white.withAlphaComponent(0.25).setStroke()
  base.lineWidth = 5
  base.stroke()
  NSGraphicsContext.saveGraphicsState()
  shadow(-20, 28, 0.22)
  let tab = rounded(225, 478, 260, 244, 48)
  rgb(0x83ffeb).setFill()
  tab.fill()
  gradient(rounded(225, 305, 559, 355, 52), 0x8efaea, 0x31bdbf)
  NSGraphicsContext.restoreGraphicsState()
  gradient(rounded(253, 350, 503, 272, 33), 0xffffff, 0xa5f2ff)
  gradient(rounded(219, 296, 571, 268, 49), 0x47ead7, 0x0aa4ac)
  NSGraphicsContext.saveGraphicsState()
  shadow(-12, 14, 0.36)
  let lens = NSBezierPath(ovalIn: NSRect(x: 340, y: 360, width: 313, height: 313))
  let handle = NSBezierPath()
  handle.move(to: NSPoint(x: 610, y: 404))
  handle.line(to: NSPoint(x: 753, y: 261))
  handle.lineWidth = 71
  handle.lineCapStyle = .round
  NSColor.white.setStroke()
  handle.stroke()
  gradient(lens, 0x1b82ad, 0x173e72)
  lens.lineWidth = 52
  lens.stroke()
  NSGraphicsContext.restoreGraphicsState()
  func star(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat) {
    let p = NSBezierPath()
    p.move(to: NSPoint(x: x, y: y + r))
    for i in 0..<4 {
      let t = CGFloat(i) * .pi / 2
      func pt(_ dx: CGFloat, _ dy: CGFloat) -> NSPoint {
        NSPoint(x: x + r * (dx * cos(t) + dy * sin(t)), y: y + r * (dy * cos(t) - dx * sin(t)))
      }
      p.curve(to: pt(1, 0), controlPoint1: pt(0.15, 0.20), controlPoint2: pt(0.20, 0.15))
    }
    p.close()
    NSColor.white.setFill()
    p.fill()
  }
  star(497, 517, 89)
  star(710, 737, 64)
}
// Draw the four suite icons from the same rounded tile, depth and highlight.
func suiteIcon(_ app: String) {
  let palette: [String: (Int, Int, Int)] = [
    "Trail": (0x3177b5, 0x10294d, 0x71ffe4),
    "WindowTrail": (0x7076ed, 0x302477, 0xb3eaff),
    "ClipTrail": (0x129c99, 0x074c60, 0xb5fff0),
    "BarTrail": (0xe69247, 0x953347, 0xffdda2),
  ]
  guard let (top, bottom, accent) = palette[app] else { fatalError("Unknown icon") }
  func tile(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ r: CGFloat, _ tint: Int) {
    let path = NSBezierPath(
      roundedRect: NSRect(x: x, y: y, width: w, height: h), xRadius: r, yRadius: r)
    rgb(tint).setFill()
    path.fill()
  }
  let base = NSBezierPath(
    roundedRect: NSRect(x: 100, y: 100, width: 824, height: 824), xRadius: 191, yRadius: 191)
  NSGraphicsContext.saveGraphicsState()
  shadow(-16, 22, 0.32)
  rgb(bottom).setFill()
  base.fill()
  NSGraphicsContext.restoreGraphicsState()
  gradient(base, top, bottom)
  NSColor.white.withAlphaComponent(0.24).setStroke()
  base.lineWidth = 5
  base.stroke()
  NSGraphicsContext.saveGraphicsState()
  shadow(-10, 17, 0.25)
  switch app {
  case "Trail":
    func ridge(_ points: [(CGFloat, CGFloat)], _ color: Int) {
      let path = NSBezierPath()
      path.move(to: NSPoint(x: points[0].0, y: points[0].1))
      for pt in points.dropFirst() { path.line(to: NSPoint(x: pt.0, y: pt.1)) }
      path.lineCapStyle = .round
      path.lineJoinStyle = .round
      path.lineWidth = 78
      rgb(color).setStroke()
      path.stroke()
    }
    ridge([(242, 341), (460, 682), (641, 398)], 0xffffff)
    ridge([(446, 341), (654, 572), (789, 341)], accent)
    tile(659, 690, 93, 93, 47, accent)
  case "WindowTrail":
    tile(231, 281, 562, 462, 69, 0xffffff)
    tile(269, 319, 210, 315, 29, 0x4447a1)
    tile(511, 319, 244, 315, 29, 0x4447a1)
    tile(520, 328, 226, 297, 22, accent)
    for x in [282, 331, 380] { tile(CGFloat(x), 671, 26, 26, 13, 0x4946a6) }
  case "ClipTrail":
    tile(288, 226, 448, 536, 65, accent)
    tile(321, 255, 382, 466, 40, 0xffffff)
    tile(395, 682, 234, 114, 39, 0x06656c)
    tile(430, 717, 164, 47, 22, accent)
    for (y, w) in [(563, 259), (477, 259), (391, 162)] {
      tile(382, CGFloat(y), CGFloat(w), 35, 17, 0x127c80)
    }
  default:
    tile(222, 562, 580, 153, 63, 0xffffff)
    for x in [272, 372, 472] { tile(CGFloat(x), 611, 55, 55, 28, 0xba5445) }
    tile(629, 611, 118, 55, 27, 0xba5445)
    tile(249, 318, 224, 174, 49, accent)
    tile(529, 318, 246, 174, 49, 0xffffff)
  }
  NSGraphicsContext.restoreGraphicsState()
}
let dir = URL(fileURLWithPath: CommandLine.arguments[1])
for n in [16, 32, 128, 256, 512] {
  for scale in [1, 2] {
    let pixels = n * scale
    let rep = NSBitmapImageRep(
      bitmapDataPlanes: nil, pixelsWide: pixels, pixelsHigh: pixels, bitsPerSample: 8,
      samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
      bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)!
    let factor = CGFloat(pixels) / 1024
    NSGraphicsContext.current!.cgContext.scaleBy(x: factor, y: factor)
    if CommandLine.arguments.count > 3 { suiteIcon(CommandLine.arguments[3]) } else { render() }
    NSGraphicsContext.restoreGraphicsState()
    let name = "icon_\(n)x\(n)" + (scale == 2 ? "@2x" : "") + ".png"
    try rep.representation(using: .png, properties: [:])!.write(
      to: dir.appendingPathComponent(name))
  }
}
func chunk(_ key: String, _ content: Data) -> Data {
  var count = UInt32(8 + content.count).bigEndian
  return Data(key.utf8) + withUnsafeBytes(of: &count) { Data($0) } + content
}
let keys = [
  ["icp4", "ic11"], ["icp5", "ic12"], ["ic07", "ic13"], ["ic08", "ic14"], ["ic09", "ic10"],
]
var body = Data()
for (i, n) in [16, 32, 128, 256, 512].enumerated() {
  for index in 0..<2 {
    let name = "icon_\(n)x\(n)" + (index == 1 ? "@2x" : "") + ".png"
    body += chunk(keys[i][index], try Data(contentsOf: dir.appendingPathComponent(name)))
  }
}
try chunk("icns", body).write(to: URL(fileURLWithPath: CommandLine.arguments[2]))
