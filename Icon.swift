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
    render()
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
