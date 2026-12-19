import Foundation

@main struct Benchmark {
  static func main() {
    let requested = Set(CommandLine.arguments.dropFirst())
    let apps = Product.installed().filter { requested.isEmpty || requested.contains($0.bundleID) }
    guard !apps.isEmpty else {
      print("No matching applications")
      exit(1)
    }
    var times = [Double]()
    var matches = 0
    for _ in 0..<3 {
      for app in apps {
        let start = ProcessInfo.processInfo.systemUptime
        let report = ScannerEngine.local.scan(app)
        times.append(1000 * (ProcessInfo.processInfo.systemUptime - start))
        matches += report.rows.count
      }
    }
    times.sort()
    print(
      "Scans", times.count, "rows", matches, "median ms", times[times.count / 2], "p95 ms",
      times[Int(0.95 * Double(times.count))])
  }
}
