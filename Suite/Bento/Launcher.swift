import SwiftUI

@MainActor final class Launcher: ObservableObject {
  @Published var running = Set<BentoItem>()
  @Published var otherCopies = Set<BentoItem>()
  @Published var urls: [BentoItem: URL] = [:]
  @Published var icons: [BentoItem: NSImage] = [:]
  @Published var pending: BentoItem?
  @Published var error: String?
  @Published var starting = Set<BentoItem>()
  let directory: URL
  init(directory: URL = Bundle.main.bundleURL.deletingLastPathComponent()) {
    self.directory = directory
    refresh()
  }

  func refresh() {
    urls = [:]
    icons = [:]
    for item in BentoItem.allCases {
      guard let url = item.sibling(in: directory) else { continue }
      urls[item] = url
      if let image = NSImage(
        contentsOf: url.appendingPathComponent("Contents/Resources/" + item.rawValue + ".icns"))
      {
        icons[item] = image
      } else {
        icons[item] = NSWorkspace.shared.icon(forFile: url.path)
      }
    }
    updateRunning()
  }
  func updateRunning() {
    var local = Set<BentoItem>()
    var outside = Set<BentoItem>()
    for item in BentoItem.allCases {
      for app in NSRunningApplication.runningApplications(withBundleIdentifier: item.identifier) {
        if let url = urls[item],
          app.bundleURL?.resolvingSymlinksInPath().path == url.resolvingSymlinksInPath().path
        {
          local.insert(item)
        } else {
          outside.insert(item)
        }
      }
    }
    running = local
    otherCopies = outside
  }
  func open(_ item: BentoItem) {
    guard !starting.contains(item) else { return }
    guard let url = item.sibling(in: directory) else {
      refresh()
      error =
        "Keep \(item.rawValue).app in the same folder as Bento.app. The copy is missing or has an unexpected identity."
      return
    }
    guard item.isIntact(at: url) else {
      error =
        "The signature for \(item.rawValue) could not be verified. Restore or rebuild the suite."
      return
    }
    updateRunning()
    if otherCopies.contains(item) {
      error =
        "Another copy of \(item.rawValue) is already running. Quit it when you’re ready, then open the suite copy here."
      return
    }
    starting.insert(item)
    NSWorkspace.shared.openApplication(at: url, configuration: NSWorkspace.OpenConfiguration()) {
      [weak self] _, problem in
      Task { @MainActor in
        guard let self else { return }
        self.starting.remove(item)
        self.updateRunning()
        if let problem { self.error = problem.localizedDescription }
      }
    }
  }
  func handle(_ name: String, _ args: Object) -> Object {
    if name == "bento_status" {
      updateRunning()
      return [
        "utilities": BentoItem.allCases.map { item -> Object in
          [
            "app": item.rawValue, "available": item.sibling(in: directory) != nil,
            "running": running.contains(item), "anotherCopyRunning": otherCopies.contains(item),
            "accessDescription": item.permission,
          ]
        }
      ]
    }
    guard name == "bento_request_open", let label = args["app"] as? String,
      let item = BentoItem(rawValue: label), item.sibling(in: directory) != nil
    else {
      return ["error": "Choose an available utility by its exact name."]
    }
    guard pending == nil, error == nil, starting.isEmpty, NSApp.modalWindow == nil else {
      return ["error": "Finish the current request first."]
    }
    NSApp.activate(ignoringOtherApps: true)
    NSApp.windows.first(where: { $0.canBecomeMain })?.makeKeyAndOrderFront(nil)
    pending = item
    return ["result": "Awaiting local confirmation. No launch yet."]
  }
}

struct LauncherCard: View {
  @ObservedObject var model: Launcher
  let item: BentoItem
  var body: some View {
    let ready = model.urls[item] != nil
    let active = model.running.contains(item)
    VStack(alignment: .leading, spacing: 11) {
      HStack(spacing: 10) {
        if let icon = model.icons[item] {
          Image(nsImage: icon).resizable().interpolation(.high).frame(width: 56, height: 56)
            .accessibilityHidden(true)
        } else {
          Image(systemName: "app.dashed").font(.largeTitle).frame(width: 56, height: 56)
        }
        VStack(alignment: .leading, spacing: 4) {
          Text(item.rawValue).font(.system(size: 19, weight: .semibold))
          HStack(spacing: 6) {
            Circle().fill(
              !ready ? Color.orange : active ? Color.green : Color.secondary.opacity(0.45)
            )
            .frame(width: 7, height: 7)
            Text(
              !ready
                ? "Unavailable"
                : model.otherCopies.contains(item)
                  ? "Other copy running" : active ? "Running" : "Ready"
            ).font(.callout)
              .foregroundStyle(.secondary)
          }
        }
        Spacer()
        Button(model.starting.contains(item) ? "Opening…" : active ? "Show" : "Open") {
          model.open(item)
        }
        .controlSize(.regular).disabled(!ready || model.starting.contains(item))
        .accessibilityLabel("Open " + item.rawValue)
      }
      Text(item.summary).font(.body).fixedSize(horizontal: false, vertical: true)
      Spacer(minLength: 0)
      Divider()
      Label(item.permission, systemImage: "lock.shield").font(.callout).foregroundStyle(.secondary)
    }.padding(17).frame(maxWidth: .infinity, minHeight: 165, alignment: .leading).modifier(
      SuiteSurface()
    )
    .contextMenu {
      if let url = model.urls[item] {
        Button("Show in Finder") { NSWorkspace.shared.activateFileViewerSelecting([url]) }
      }
    }
  }
}

struct LauncherView: View {
  @ObservedObject var model: Launcher
  @ObservedObject var agent: SuiteAgent
  var body: some View {
    VStack(spacing: 0) {
      VStack(alignment: .leading, spacing: 18) {
        HStack(spacing: 12) {
          Image(nsImage: NSApplication.shared.applicationIconImage).resizable().frame(
            width: 62, height: 62)
          VStack(alignment: .leading, spacing: 3) {
            Text("Bento").font(.system(size: 30, weight: .bold, design: .rounded))
            Text("Each utility runs independently.").foregroundStyle(.secondary)
          }
          Spacer()
          Button {
            NSWorkspace.shared.open(model.directory)
          } label: {
            Label("Show Folder", systemImage: "folder")
          }
          Button {
            model.refresh()
          } label: {
            Image(systemName: "arrow.clockwise")
          }
          .accessibilityLabel("Refresh utilities").keyboardShortcut("r")
        }
        Grid(horizontalSpacing: 14, verticalSpacing: 14) {
          GridRow {
            LauncherCard(model: model, item: .app)
            LauncherCard(model: model, item: .window)
          }
          GridRow {
            LauncherCard(model: model, item: .clip)
            LauncherCard(model: model, item: .bar)
          }
        }
        Text(
          "Manage permissions and agent access inside each utility. Quitting Bento leaves your tools running."
        )
        .font(.callout).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
      }.padding(22)
      Divider()
      SuiteAgentFooter(agent: agent) {
        Label("No special access", systemImage: "lock.shield")
        Divider().frame(height: 13)
        Text("\(model.running.count) of 4 running").foregroundStyle(.secondary)
      }
    }
    .frame(minWidth: 760, minHeight: 556)
    .background(Color(nsColor: .windowBackgroundColor))
    .onAppear { [model, agent] in
      agent.handler = { [weak model, weak agent] name, args in
        guard let model, let agent, !agent.setup else { return ["error": "Launcher busy."] }
        return model.handle(name, args)
      }
    }
    .onChange(of: agent.enabled) { _, enabled in if !enabled { model.pending = nil } }
    .onReceive(
      NSWorkspace.shared.notificationCenter.publisher(
        for: NSWorkspace.didLaunchApplicationNotification)
    ) { _ in model.updateRunning() }
    .onReceive(
      NSWorkspace.shared.notificationCenter.publisher(
        for: NSWorkspace.didTerminateApplicationNotification)
    ) { _ in model.updateRunning() }
    .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification))
    { _ in model.refresh() }
    .alert(
      "Open \(model.pending?.rawValue ?? "utility") for a local agent?",
      isPresented: Binding(get: { model.pending != nil }, set: { if !$0 { model.pending = nil } }),
      presenting: model.pending
    ) { item in
      Button("Cancel", role: .cancel) { model.pending = nil }
      Button("Open") { if agent.enabled { model.open(item) } }
    } message: { _ in
      Text("The utility will keep its own permissions and MCP settings.")
    }
    .alert(
      "Couldn’t open utility",
      isPresented: Binding(get: { model.error != nil }, set: { if !$0 { model.error = nil } })
    ) {
      Button("OK") { model.error = nil }
    } message: {
      Text(model.error ?? "")
    }
  }
}

#if !SUITE_TESTS
  final class BentoDelegate: NSObject, NSApplicationDelegate {
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }
  }
  @main struct BentoApp: App {
    @NSApplicationDelegateAdaptor(BentoDelegate.self) var delegate
    @StateObject var model = Launcher()
    @StateObject var agent = SuiteAgent()
    var body: some Scene {
      Window("Bento", id: "home") { LauncherView(model: model, agent: agent) }
        .defaultSize(width: 840, height: 570).windowResizability(.contentMinSize)
    }
  }
#endif
