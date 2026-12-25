import AppKit
import Combine
import SwiftUI

@MainActor final class PowerModel: ObservableObject {
  @Published var reading = Reading()
  @Published var history = History()
  @Published var profile: Profile = .everyday
  @Published var awake = false
  @Published var error: String?
  @Published var updated = Date()
  @Published var loading = false
  @Published var clearPrompt = false
  private let hold = IdleHold()
  private var lastHealth = Date.distantPast
  private var health: (Int?, Int?, String?) = (nil, nil, nil)
  private let storage = UserDefaults.standard
  init() {
    profile = Profile(rawValue: storage.string(forKey: "usage") ?? "") ?? .everyday
    if let data = storage.data(forKey: "batteryHistory"),
      let h = try? JSONDecoder().decode(History.self, from: data)
    {
      history = h
    }
    refresh()
  }
  func select(_ p: Profile) {
    if p != profile {
      if awake { setAwake(false) }
      profile = p
      storage.set(p.rawValue, forKey: "usage")
    }
  }
  func refresh(force: Bool = false) {
    let now = Date()
    var r = Sensors.sample()
    r.cycles = health.0 ?? r.cycles
    if let maximum = health.1 {
      r.health = maximum
      r.estimated = false
    }
    if !r.needsService { r.condition = health.2 ?? r.condition }
    reading = r
    updated = now
    if awake && !r.canHold(profile) { setAwake(false) }
    if let percent = r.charge, let ac = r.ac {
      let old = history.values.last?.time
      history.add(percent, ac, now)
      if history.values.last?.time != old {
        storage.set(try? JSONEncoder().encode(history), forKey: "batteryHistory")
      }
    }
    if !loading && (force || now.timeIntervalSince(lastHealth) > 1800) {
      loading = true
      Task {
        health = await Task.detached(priority: .utility) { Sensors.health() }.value
        lastHealth = Date()
        loading = false
        refresh()
      }
    }
  }
  func clear() {
    history = History()
    storage.removeObject(forKey: "batteryHistory")
  }
  func setAwake(_ requested: Bool) {
    if requested { refresh() }
    let value = requested && reading.canHold(profile)
    error =
      hold.set(value)
      ? nil : "macOS could not change idle sleep. Quit to release any remaining request."
    awake = hold.active
  }
  func handle(_ name: String, _ args: Object) -> Object {
    if name == "bentopower_profiles" {
      return [
        "profiles": Profile.allCases.map {
          ["profile": $0.rawValue, "guide": $0.guidance, "charging": reading.advice($0)]
        }
      ]
    }
    guard name == "bentopower_status" else { return ["error": "Unknown command"] }
    refresh()
    var data: Object = [
      "profile": profile.rawValue, "power": reading.power, "thermal": reading.thermal,
      "idleHold": awake, "chargeControl": "Managed by macOS",
      "sampleTime": ISO8601DateFormatter().string(from: updated),
    ]
    data["chargePercent"] = reading.charge
    data["cycles"] = reading.cycles
    data["maximumCapacityPercent"] = reading.health
    data["condition"] = reading.condition
    data["capacityIsEstimate"] = reading.estimated
    return data
  }
}

struct Dashboard: View {
  @ObservedObject var model: PowerModel
  @ObservedObject var agent: SuiteAgent
  private let timer = Timer.publish(every: 15, on: .main, in: .common).autoconnect()
  private var r: Reading { model.reading }
  private var mint: Color { Color(nsColor: .systemTeal) }
  private var profile: Profile { model.profile }
  var body: some View {
    VStack(spacing: 0) {
      HStack(spacing: 0) {
        VStack(alignment: .leading, spacing: 6) {
          HStack(spacing: 8) {
            Image(nsImage: NSApp.applicationIconImage).resizable().frame(width: 42, height: 42)
            Text("BentoPower").font(.system(size: 19, weight: .bold, design: .rounded))
          }.padding(.bottom, 23)
          Text("HOW YOU USE THIS MAC").font(.system(size: 10, weight: .semibold)).foregroundColor(
            .secondary
          ).padding(.leading, 10).padding(.bottom, 5)
          ForEach(Profile.allCases, id: \.self) { p in
            Button {
              model.select(p)
            } label: {
              HStack(spacing: 11) {
                Image(systemName: p.icon).frame(width: 22).font(.system(size: 16))
                VStack(alignment: .leading, spacing: 3) {
                  Text(p.rawValue).font(.headline)
                  Text(p.detail).font(.caption).opacity(0.83)
                }
                Spacer()
              }.padding(11).contentShape(Rectangle())
                .foregroundColor(profile == p ? .white : .primary)
                .background(
                  RoundedRectangle(cornerRadius: 10).fill(
                    profile == p ? Color(red: 0.04, green: 0.44, blue: 0.42) : .clear))
            }.buttonStyle(.plain).accessibilityAddTraits(profile == p ? .isSelected : [])
          }
          Spacer()
          Button("Linux server guide…") {
            if let url = Bundle.main.url(forResource: "Linux", withExtension: nil) {
              NSWorkspace.shared.open(url)
            }
          }.buttonStyle(.link).padding(.leading, 10)
          Text("Profiles update guidance. Power controls are opt-in.").font(.caption)
            .foregroundColor(.secondary).fixedSize(horizontal: false, vertical: true).padding(10)
        }.padding(16).frame(width: 228).background(.regularMaterial)
        Divider()
        ScrollView {
          VStack(alignment: .leading, spacing: 16) {
            HStack {
              VStack(alignment: .leading, spacing: 4) {
                Text(profile.rawValue).font(.system(size: 26, weight: .bold, design: .rounded))
                Text(
                  (r.model == "MacBookPro12,1" ? "13″ MacBook Pro · Early 2015" : r.model)
                    + "   ·   macOS "
                    + ProcessInfo.processInfo.operatingSystemVersionString.components(
                      separatedBy: " ("
                    ).first!.replacingOccurrences(of: "Version ", with: "")
                ).font(.callout).foregroundColor(.secondary)
              }
              Spacer()
              if model.loading { ProgressView().controlSize(.small) }
              Button {
                model.refresh(force: true)
              } label: {
                Image(systemName: "arrow.clockwise")
              }.help("Refresh readings").accessibilityLabel("Refresh readings")
            }
            metrics
            controls
            graph
          }.padding(22).frame(maxWidth: .infinity, alignment: .leading)
        }
      }
      Divider()
      SuiteAgentFooter(agent: agent) {
        Label("Battery · Read only", systemImage: "lock.shield")
        Divider().frame(height: 13)
        Text(model.awake ? "Idle sleep paused on AC" : "Idle sleep · System")
        if model.awake { Button("Release") { model.setAwake(false) } }
        Spacer()
        Text(model.updated, style: .time).foregroundColor(.secondary)
      }
    }.frame(minWidth: 870, minHeight: 645).background(Color(nsColor: .windowBackgroundColor))
      .onAppear { [model, agent] in
        agent.handler = { [weak model] name, args in
          model?.handle(name, args) ?? ["error": "Unavailable"]
        }
      }
      .onReceive(timer) { _ in model.refresh() }
      .onReceive(
        NSWorkspace.shared.notificationCenter.publisher(for: NSWorkspace.didWakeNotification)
      ) { _ in model.refresh() }
      .onReceive(
        NotificationCenter.default.publisher(for: ProcessInfo.thermalStateDidChangeNotification)
      ) { _ in model.refresh() }
      .onReceive(NotificationCenter.default.publisher(for: NSApplication.willTerminateNotification))
    { _ in
      model.setAwake(false)
      agent.stop()
    }
      .alert("Clear battery history?", isPresented: $model.clearPrompt) {
        Button("Clear", role: .destructive) { model.clear() }
        Button("Cancel", role: .cancel) {}
      } message: {
        Text("New samples will be recorded while BentoPower is open.")
      }
  }
  private func stat(_ title: String, _ value: String, _ icon: String) -> some View {
    VStack(alignment: .leading, spacing: 7) {
      Label(title, systemImage: icon).font(.caption).foregroundColor(.secondary)
      Text(value).font(.system(size: 17, weight: .semibold, design: .rounded)).minimumScaleFactor(
        0.7
      ).lineLimit(2)
    }.frame(maxWidth: .infinity, alignment: .leading)
  }
  private var metrics: some View {
    HStack(spacing: 21) {
      ZStack {
        Circle().stroke(Color.secondary.opacity(0.12), lineWidth: 12)
        Circle().trim(from: 0, to: CGFloat(r.charge ?? 0) / 100)
          .stroke(
            AngularGradient(colors: [.blue, mint, .green, mint, .blue], center: .center),
            style: StrokeStyle(lineWidth: 12, lineCap: .round)
          ).rotationEffect(.degrees(-90))
        VStack(spacing: 0) {
          Text(r.charge.map { "\($0)%" } ?? "—").font(
            .system(size: 31, weight: .bold, design: .rounded))
          Text("Charge").font(.caption).foregroundColor(.secondary)
        }
      }.frame(width: 118, height: 118).padding(6)
      VStack(alignment: .leading, spacing: 13) {
        Label(r.power, systemImage: r.ac == true ? "bolt.fill" : "battery.75").font(.headline)
          .foregroundColor(.primary)
        Divider()
        HStack {
          stat(
            r.estimated ? "Est. capacity" : "Max capacity",
            r.health.map { "\($0)%" } ?? "Unavailable", "heart")
          stat("Cycles", r.cycles.map(String.init) ?? "Unavailable", "arrow.triangle.2.circlepath")
        }
        HStack {
          stat("Condition", r.condition ?? "Unavailable", "stethoscope")
          stat("System thermal", r.thermal, "thermometer")
        }
      }
    }.padding(18).modifier(SuiteSurface())
  }
  private var controls: some View {
    VStack(alignment: .leading, spacing: 11) {
      HStack {
        Label(
          r.heatRisk || r.needsService ? "Check this Mac" : "Charging plan",
          systemImage: "bolt.shield"
        ).font(.headline)
        Spacer()
        Text("Managed by macOS").font(.caption).foregroundColor(.secondary)
        Button("Battery settings…") {
          NSWorkspace.shared.open(
            URL(string: "x-apple.systempreferences:com.apple.preference.battery")!)
        }
      }
      Text(r.advice(profile)).fixedSize(horizontal: false, vertical: true)
      Text(profile.guidance).foregroundColor(.secondary).fixedSize(
        horizontal: false, vertical: true)
      if profile.allowsHold {
        Divider()
        Toggle(
          "Prevent idle sleep on AC for this session",
          isOn: Binding(get: { model.awake }, set: { model.setAwake($0) })
        ).toggleStyle(.switch).disabled(!model.awake && !r.canHold(profile))
        Text(
          "Closing the lid can still put this Mac to sleep. Ends on unplug, thermal warning, profile change or quit."
        ).font(.caption).foregroundColor(.secondary).fixedSize(horizontal: false, vertical: true)
      }
      if let error = model.error { Text(error).foregroundColor(.orange) }
    }.padding(16).modifier(SuiteSurface())
  }
  private var graph: some View {
    VStack(alignment: .leading, spacing: 9) {
      HStack {
        Text("Charge · Last 24 hours").font(.headline)
        Spacer()
        Label("AC", systemImage: "bolt.fill").foregroundColor(mint)
        Label("Battery", systemImage: "battery.50").foregroundColor(.blue)
        Button("Clear…") { model.clearPrompt = true }.buttonStyle(.link).disabled(
          model.history.values.isEmpty)
      }
      Canvas { ctx, size in
        for n in 0...2 {
          var guide = Path()
          let y = CGFloat(n) * size.height / 2
          guide.move(to: .init(x: 0, y: y))
          guide.addLine(to: .init(x: size.width, y: y))
          ctx.stroke(guide, with: .color(.secondary.opacity(0.16)), lineWidth: 1)
        }
        var previous: (CGPoint, Date)?
        for v in model.history.values {
          let age = model.updated.timeIntervalSince(v.time)
          guard (0...86400).contains(age) else { continue }
          let pt = CGPoint(
            x: 3 + (1 - age / 86400) * (size.width - 6),
            y: 3 + (1 - Double(v.percent) / 100) * (size.height - 6))
          let color: Color = v.ac ? mint : .blue
          if let prev = previous, v.time.timeIntervalSince(prev.1) < 660 {
            var line = Path()
            line.move(to: prev.0)
            line.addLine(to: pt)
            ctx.stroke(line, with: .color(color), lineWidth: 2.5)
          }
          ctx.fill(
            Path(ellipseIn: CGRect(x: pt.x - 2.5, y: pt.y - 2.5, width: 5, height: 5)),
            with: .color(color))
          previous = (pt, v.time)
        }
      }.frame(height: 52).padding(.horizontal, 3).padding(.vertical, 4)
      HStack {
        Text("24h ago")
        Spacer()
        Text(model.history.values.count < 2 ? "Samples every 5 minutes while open" : "12h ago")
        Spacer()
        Text("Now")
      }.font(.caption).foregroundColor(.secondary)
    }.padding(16).modifier(SuiteSurface())
  }
}

#if !POWER_TESTS
  final class PowerDelegate: NSObject, NSApplicationDelegate {
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }
  }
  @main struct PowerApp: App {
    @NSApplicationDelegateAdaptor(PowerDelegate.self) var delegate
    @StateObject var model = PowerModel()
    @StateObject var agent = SuiteAgent()
    var body: some Scene {
      WindowGroup("BentoPower") {
        Dashboard(model: model, agent: agent).frame(idealWidth: 945, idealHeight: 735)
      }.commands { CommandGroup(replacing: .newItem) {} }
    }
  }
#endif
