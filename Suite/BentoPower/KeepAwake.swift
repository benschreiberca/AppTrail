import AppKit
import SwiftUI
import UniformTypeIdentifiers

struct KeepAwakePage: View {
  @ObservedObject var model: PowerModel
  private var draft: AwakeConfig { model.draft }
  private var active: Bool { model.session != nil }
  private var tint: Color { Color(red: 0.33, green: 0.32, blue: 0.78) }
  private var restrictions: String? {
    if case .end(let why) = draft.make(at: Date()).evaluate(model.input(for: draft, now: Date())) {
      return why.rawValue
    }
    return nil
  }
  var body: some View {
    VStack(alignment: .leading, spacing: 16) {
      banner
      if let session = model.session {
        VStack(alignment: .leading, spacing: 15) {
          Label(model.awake ? "Session in progress" : "Automation enabled", systemImage: "clock")
            .font(.headline)
          Divider()
          detail("Session", session.config.label)
          if let end = session.deadline {
            HStack {
              Text("Time remaining").foregroundColor(.secondary)
              Spacer()
              Text(end, style: .timer).monospacedDigit().multilineTextAlignment(.trailing)
            }
          }
          detail("Display", session.config.displayOn ? "Stay on" : "Allow display sleep")
          detail(
            "Power",
            session.config.powerOnly
              ? "Plugged in only" : "Stop at \(session.config.reserve)% on battery")
          if session.config.mode == .automatic && session.config.trigger == .schedule {
            detail(
              "Daily window",
              clockText(session.config.startMinute) + " – " + clockText(session.config.endMinute))
          }
          if session.config.mode == .automatic && session.config.watchesApp {
            detail("App", session.config.appName ?? "Selected app")
          }
          if session.config.mode == .automatic && session.config.trigger == .drive {
            detail("Drive", session.config.driveName ?? "Selected volume")
          }
          if let url = session.config.file, session.config.mode == .download {
            detail("Watching", url.lastPathComponent)
          }
          if session.config.mode == .timer || session.config.mode == .until {
            Button("Extend by 15 minutes") { model.extendSession() }
          }
        }.padding(19).modifier(SuiteSurface())
      } else {
        VStack(alignment: .leading, spacing: 15) {
          Text("When should your Mac stay awake?").font(.system(size: 15, weight: .semibold))
          Picker("Session type", selection: $model.draft.mode) {
            ForEach(AwakeMode.allCases, id: \.self) { item in Text(item.rawValue).tag(item) }
          }.labelsHidden().pickerStyle(.segmented).accessibilityLabel("Session type")
          options
          Divider()
          setting(
            "display", "Also keep the display on",
            draft.displayOn
              ? "Useful for a presentation or a dashboard."
              : "The display can sleep while background tasks continue.", $model.draft.displayOn)
          if draft.mode != .automatic || (draft.trigger != .power && draft.trigger != .charging) {
            setting(
              "battery.75", "Allow battery power",
              draft.allowBattery
                ? "End the session when charge reaches your reserve."
                : draft.mode == .automatic
                  ? "Pause the rule when unplugged and resume on power."
                  : "Unplugging ends the session to protect your battery.",
              $model.draft.allowBattery)
            if draft.allowBattery {
              Picker("Battery reserve", selection: $model.draft.reserve) {
                ForEach([20, 25, 30, 40, 50, 60], id: \.self) { Text("\($0)%").tag($0) }
              }.frame(width: 210).padding(.leading, 33)
            }
          }
        }.padding(18).modifier(SuiteSurface())
        if let blocked = restrictions {
          Label(blocked, systemImage: "info.circle").foregroundColor(.secondary)
        }
      }
      if let message = model.error ?? model.sessionNote {
        Text(message).foregroundColor(model.error == nil ? .secondary : .orange).fixedSize(
          horizontal: false, vertical: true)
      }
      HStack(alignment: .top, spacing: 10) {
        Image(systemName: "lock.shield").foregroundColor(.secondary)
        Text(
          "Keep Awake prevents idle sleep. Closing the lid or choosing Sleep can still put your Mac to sleep. Sessions continue in the menu bar until they end or you quit."
        ).font(.callout).foregroundColor(.secondary).fixedSize(horizontal: false, vertical: true)
      }
    }.onChange(of: model.draft.mode) { mode in
      model.sessionNote = nil
      if mode == .until && draft.until <= Date() {
        model.draft.until = Date().addingTimeInterval(3600)
      }
    }
  }

  private var banner: some View {
    HStack(spacing: 16) {
      VStack(alignment: .leading, spacing: 8) {
        HStack(spacing: 6) {
          Circle().fill(
            active ? (model.awake ? Color.mint : Color.yellow) : Color.white.opacity(0.65)
          ).frame(width: 7, height: 7)
          Text(
            active ? (model.awake ? "ACTIVE" : "WAITING") : restrictions == nil ? "READY" : "SETUP"
          ).font(
            .system(size: 11, weight: .bold)
          ).tracking(1.3)
        }.foregroundColor(Color.white.opacity(0.86))
        Text(active ? model.sessionStatus : draft.label).font(
          .system(size: 25, weight: .bold, design: .rounded)
        ).foregroundColor(.white).lineLimit(2).minimumScaleFactor(0.8)
        Button {
          if active {
            model.stopSession("Session stopped. macOS manages idle sleep again.")
          } else {
            model.startSession(draft)
          }
        } label: {
          Label(
            active ? "Stop session" : draft.mode == .automatic ? "Enable rule" : "Start session",
            systemImage: active ? "stop.fill" : "play.fill"
          )
          .font(.system(size: 13, weight: .semibold)).padding(.horizontal, 15).padding(.vertical, 8)
          .foregroundColor(Color(red: 0.16, green: 0.15, blue: 0.4))
          .background(
            RoundedRectangle(cornerRadius: 8).fill(
              Color.white.opacity(!active && restrictions != nil ? 0.55 : 1)))
        }.buttonStyle(.plain).disabled(!active && restrictions != nil).padding(.top, 4)
      }.frame(maxWidth: .infinity, alignment: .leading)
      Spacer(minLength: 180)
    }.padding(.horizontal, 23).padding(.vertical, 18).frame(maxWidth: .infinity)
      .background(NightScene()).clipShape(RoundedRectangle(cornerRadius: 16))
  }
  private func detail(_ key: String, _ value: String) -> some View {
    HStack {
      Text(key).foregroundColor(.secondary)
      Spacer()
      Text(value).fontWeight(.medium).lineLimit(2).truncationMode(.middle)
    }
  }
  private func setting(_ icon: String, _ label: String, _ why: String, _ binding: Binding<Bool>)
    -> some View
  {
    HStack(spacing: 11) {
      Image(systemName: icon).frame(width: 22).font(.system(size: 16)).foregroundColor(.indigo)
      VStack(alignment: .leading, spacing: 3) {
        Text(label).fontWeight(.semibold)
        Text(why).font(.callout).foregroundColor(.secondary).fixedSize(
          horizontal: false, vertical: true)
      }
      Spacer()
      Toggle(label, isOn: binding).toggleStyle(.switch).labelsHidden().tint(tint)
    }
  }
  private func clockText(_ value: Int) -> String {
    Calendar.current.date(bySettingHour: value / 60, minute: value % 60, second: 0, of: Date())?
      .formatted(date: .omitted, time: .shortened) ?? "—"
  }
  private func clockBinding(_ binding: Binding<Int>) -> Binding<Date> {
    Binding(
      get: {
        Calendar.current.date(
          bySettingHour: binding.wrappedValue / 60, minute: binding.wrappedValue % 60, second: 0,
          of: Date()) ?? Date()
      }, set: { binding.wrappedValue = AwakeInput.minute(of: $0) })
  }
  private func chooseApp() {
    let panel = NSOpenPanel()
    panel.allowedContentTypes = [.applicationBundle]
    panel.directoryURL = URL(fileURLWithPath: "/Applications")
    panel.prompt = "Watch app"
    if panel.runModal() == .OK, let url = panel.url, let bundle = Bundle(url: url),
      let id = bundle.bundleIdentifier
    {
      model.draft.appID = id
      model.draft.appName = url.deletingPathExtension().lastPathComponent
    }
  }
  private func chooseDrive() {
    let panel = NSOpenPanel()
    panel.directoryURL = URL(fileURLWithPath: "/Volumes")
    panel.canChooseDirectories = true
    panel.canChooseFiles = false
    panel.prompt = "Use this volume"
    panel.message = "Choose the drive or a folder on it. Only the volume identifier is used."
    guard panel.runModal() == .OK, let url = panel.url else { return }
    let values = try? url.resourceValues(forKeys: [.volumeUUIDStringKey, .volumeNameKey])
    model.draft.driveID = values?.volumeUUIDString
    model.draft.driveName = values?.volumeName
  }
  private func chooseDownload() {
    let panel = NSOpenPanel()
    panel.canChooseDirectories = true
    panel.directoryURL =
      FileManager.default.urls(for: .downloadsDirectory, in: .userDomainMask).first
    panel.prompt = "Watch download"
    panel.message =
      "Select an in-progress .download, .crdownload or .part item. Only its presence is checked."
    guard panel.runModal() == .OK, let url = panel.url else { return }
    guard ["download", "crdownload", "part"].contains(url.pathExtension.lowercased()) else {
      model.draft.file = nil
      model.sessionNote = "Select a .download, .crdownload or .part item."
      return
    }
    model.sessionNote = nil
    model.draft.file = url
  }
  @ViewBuilder private var options: some View {
    switch draft.mode {
    case .timer:
      HStack(spacing: 8) {
        ForEach([15, 30, 60, 120, 240], id: \.self) { n in
          Button {
            model.draft.minutes = n
          } label: {
            Text(n < 60 ? "\(n) min" : n == 60 ? "1 hour" : "\(n/60) hours")
              .font(.system(size: 13, weight: .medium)).padding(.vertical, 9).frame(
                maxWidth: .infinity
              )
              .foregroundColor(draft.minutes == n ? .white : .primary)
              .background(
                RoundedRectangle(cornerRadius: 8).fill(
                  draft.minutes == n ? tint : Color.secondary.opacity(0.09)))
          }.buttonStyle(.plain).accessibilityAddTraits(draft.minutes == n ? .isSelected : [])
        }
        HStack(spacing: 4) {
          TextField("Minutes", value: $model.draft.minutes, formatter: Self.formatter).frame(
            width: 44
          ).multilineTextAlignment(.center)
          Text("min").font(.caption).fixedSize()
          Stepper("Minutes", value: $model.draft.minutes, in: 1...1440).labelsHidden()
        }.fixedSize(horizontal: true, vertical: false).help(
          "Custom duration from 1 to 1,440 minutes. Press Return to confirm.")
      }
    case .until:
      DatePicker(
        "End at", selection: $model.draft.until, displayedComponents: [.date, .hourAndMinute])
    case .unlimited:
      Text("Stay awake until you stop the session or a power safeguard takes effect.")
        .foregroundColor(.secondary)
    case .application:
      HStack {
        Button("Choose app…") { chooseApp() }
        Text(draft.appName ?? "Select a running app").lineLimit(1)
        Spacer()
      }
      Text("Start while the app is open. The session ends when it quits.").font(.callout)
        .foregroundColor(.secondary)
    case .download:
      HStack {
        Button("Choose download…") { chooseDownload() }
        Text(draft.file?.lastPathComponent ?? "No file chosen").lineLimit(1).truncationMode(.middle)
      }
      Text(
        "The session ends when the partial file disappears, including if the download is cancelled."
      ).font(.callout).foregroundColor(.secondary)
    case .automatic:
      Picker("Start automatically", selection: $model.draft.trigger) {
        ForEach(AwakeTrigger.allCases, id: \.self) { t in Text(t.rawValue).tag(t) }
      }.frame(maxWidth: 420)
      if draft.watchesApp {
        HStack {
          Button("Choose app…") { chooseApp() }
          Text(draft.appName ?? "No app chosen").lineLimit(1)
        }
      }
      if draft.trigger == .drive {
        HStack {
          Button("Choose drive…") { chooseDrive() }
          Text(draft.driveName ?? "No drive chosen").lineLimit(1)
        }
      }
      if draft.trigger == .schedule {
        HStack {
          DatePicker(
            "From", selection: clockBinding($model.draft.startMinute),
            displayedComponents: .hourAndMinute)
          DatePicker(
            "To", selection: clockBinding($model.draft.endMinute),
            displayedComponents: .hourAndMinute)
          if draft.startMinute > draft.endMinute { Text("Overnight").foregroundColor(.secondary) }
        }.frame(maxWidth: 430)
      }
      Text(
        "While BentoPower runs, the rule starts and releases Keep Awake as conditions change. It cannot wake a sleeping Mac."
      ).font(.callout).foregroundColor(.secondary).fixedSize(horizontal: false, vertical: true)
    }
  }
  private static let formatter: NumberFormatter = {
    let f = NumberFormatter()
    f.minimum = 1
    f.maximum = 1440
    f.allowsFloats = false
    return f
  }()
}

private struct NightScene: View {
  var body: some View {
    Canvas { context, size in
      let w = size.width
      let h = size.height
      context.fill(
        Path(CGRect(origin: .zero, size: size)),
        with: .linearGradient(
          Gradient(colors: [
            Color(red: 0.10, green: 0.13, blue: 0.31), Color(red: 0.22, green: 0.23, blue: 0.56),
            Color(red: 0.42, green: 0.45, blue: 0.83),
          ]), startPoint: .zero, endPoint: .init(x: w, y: h)))
      for i in 0..<44 {
        let x = w * (0.40 + CGFloat((i * 41) % 101) / 170)
        let y = h * (0.05 + CGFloat((i * 73) % 101) / 132)
        let r: CGFloat = i % 5 == 0 ? 1.5 : 0.8
        context.fill(
          Path(ellipseIn: CGRect(x: x, y: y, width: 2 * r, height: 2 * r)),
          with: .color(.white.opacity(i % 3 == 0 ? 0.85 : 0.42)))
      }
      let center = CGPoint(x: w - 115, y: h * 0.39)
      for radius in [69.0, 52, 39] {
        context.fill(
          Path(
            ellipseIn: CGRect(
              x: center.x - radius, y: center.y - radius, width: 2 * radius, height: 2 * radius)),
          with: .color(.white.opacity(0.055)))
      }
      context.draw(
        Text(Image(systemName: "moon.stars.fill")).font(.system(size: 49)).foregroundColor(
          Color(red: 1, green: 0.94, blue: 0.75)), at: center)
      for layer in 0...2 {
        var hill = Path()
        hill.move(to: CGPoint(x: w * 0.33, y: h))
        let dy = CGFloat(layer) * h * 0.12
        hill.addCurve(
          to: CGPoint(x: w, y: h * 0.46 + dy),
          control1: CGPoint(x: w * 0.60, y: h * (0.21 + CGFloat(layer) * 0.29)),
          control2: CGPoint(x: w * 0.74, y: h * 1.35 - dy))
        hill.addLine(to: CGPoint(x: w, y: h))
        hill.closeSubpath()
        let colors = [
          Color(red: 0.39, green: 0.42, blue: 0.79), Color(red: 0.23, green: 0.27, blue: 0.6),
          Color(red: 0.12, green: 0.16, blue: 0.4),
        ]
        context.fill(hill, with: .color(colors[layer].opacity(0.91)))
      }
    }.accessibilityHidden(true)
  }
}
