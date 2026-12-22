import SwiftUI

#if !SUITE_TESTS
  @main struct BentoBarApp: App {
    @NSApplicationDelegateAdaptor(BarDelegate.self) private var delegate
    @StateObject private var model = BarModel(defaults: .standard)
    @StateObject private var agent = SuiteAgent()
    @StateObject private var menus = BarMenus()

    var body: some Scene {
      Window("BentoBar", id: "bentobar") {
        BarView(model: model, agent: agent, menus: menus)
      }
      .defaultSize(width: 930, height: 635)
      .commands {
        CommandMenu("Menu Bar") {
          Button(model.state.collapsed ? "Show Hidden Icons" : "Hide Icons Left of Divider") {
            model.perform("settings", ["collapsed": !model.state.collapsed])
          }.keyboardShortcut("h", modifiers: [.command, .shift]).disabled(!model.state.enabled)
        }
      }
    }
  }

  private final class BarDelegate: NSObject, NSApplicationDelegate {
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { false }
  }
#endif

private enum BarSheet: Identifiable {
  case name(BarGroup?)
  case apps(BarGroup)
  var id: String {
    switch self {
    case .name(let group): return "rename-" + (group?.id ?? "new")
    case .apps(let group): return "apps-" + group.id
    }
  }
}

private final class BarEditor: ObservableObject {
  @Published var selection: String?
  @Published var sheet: BarSheet?
  @Published var name = ""
  @Published var search = ""
  @Published var deleting: BarGroup?
}

struct BarView: View {
  @Environment(\.openWindow) private var openWindow
  @ObservedObject var model: BarModel
  @ObservedObject var agent: SuiteAgent
  var menus: BarMenus? = nil
  @StateObject private var edit = BarEditor()
  private var state: BarState { model.state }
  private var current: BarGroup? {
    state.groups.first { $0.id == edit.selection } ?? state.groups.first
  }

  var body: some View {
    VStack(spacing: 0) {
      HStack(spacing: 0) {
        sidebar
        Divider()
        VStack(alignment: .leading, spacing: 16) {
          controls
          if let group = current {
            editor(group)
          } else {
            ContentUnavailableView {
              Label("Create a shortcut group", systemImage: "folder.badge.plus")
            } description: {
              Text(
                "Group apps you use together, then open them from the menu bar. Their original menu icons stay independent."
              )
              .frame(maxWidth: 375)
            } actions: {
              Button("New Group…") { nameSheet(nil) }.buttonStyle(.borderedProminent)
            }
          }
          if let notice = model.notice, edit.sheet == nil {
            Text(notice).font(.callout).foregroundStyle(.red)
          }
        }.padding(SuiteStyle.inset).frame(
          maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
      }
      Divider()
      SuiteAgentFooter(agent: agent) {
        Circle().fill(state.enabled ? Color.green : Color.secondary).frame(width: 7, height: 7)
        Text(state.enabled ? (state.collapsed ? "Icons hidden" : "Icons shown") : "BentoBar off")
        Button(state.enabled ? "Disable BentoBar" : "Enable BentoBar") {
          model.perform("settings", ["enabled": !state.enabled])
        }
        Divider().frame(height: 13)
        Text("\(state.visibleGroups.count) of \(state.groups.count) groups shown").foregroundStyle(
          .secondary)
      }
    }
    .frame(minWidth: SuiteStyle.minimumWindow.width, minHeight: SuiteStyle.minimumWindow.height)
    .onAppear { [model] in
      agent.handler = { [weak model] name, args in
        model?.handle(name, args) ?? ["error": "Unavailable"]
      }
      menus?.connect(model) { [openWindow] in
        openWindow(id: "bentobar")
        NSApp.activate(ignoringOtherApps: true)
      }
    }
    .task { if menus != nil { await refreshApps() } }
    .sheet(item: $edit.sheet, onDismiss: { model.notice = nil }) { sheet in
      switch sheet {
      case .name(let group): nameDialog(group)
      case .apps(let group): appPicker(group)
      }
    }
    .alert(
      "Delete “\(edit.deleting?.name ?? "")”?",
      isPresented: Binding(
        get: { edit.deleting != nil }, set: { if !$0 { edit.deleting = nil } }),
      presenting: edit.deleting
    ) { group in
      Button("Delete Group", role: .destructive) {
        model.perform("delete_group", ["groupID": group.id])
      }
      Button("Cancel", role: .cancel) {}
    } message: { _ in
      Text("This removes its shortcuts. The apps stay installed.")
    }
  }

  private func refreshApps() async {
    let apps = await Task.detached(priority: .utility) { BarApp.installed() }.value
    guard !Task.isCancelled else { return }
    model.apps = apps
    model.changed?()
  }

  private var sidebar: some View {
    VStack(alignment: .leading, spacing: 0) {
      HStack(spacing: 10) {
        SuiteSymbol(icon: "menubar.rectangle", tint: .indigo)
        Text("BentoBar").font(.title2.bold())
        Spacer()
      }.padding(SuiteStyle.inset)
      HStack {
        Text("Shortcut Groups").font(.headline).foregroundStyle(.secondary)
        Spacer()
        Button {
          nameSheet(nil)
        } label: {
          Image(systemName: "plus")
        }
        .buttonStyle(.borderless).help("New Group").accessibilityLabel("New Group")
      }.padding(.horizontal, SuiteStyle.inset)
      ScrollView {
        VStack(spacing: 3) {
          ForEach(state.groups) { group in
            let selected = group.id == current?.id
            Button {
              edit.selection = group.id
            } label: {
              HStack(spacing: 9) {
                Image(systemName: group.symbol).frame(width: 20)
                Text(group.name).lineLimit(1)
                Spacer()
                if !group.visible { Image(systemName: "eye.slash").help("Hidden") }
                Text("\(group.members.count)").monospacedDigit().opacity(0.75)
              }.padding(.vertical, 8).padding(.horizontal, 10)
                .foregroundStyle(selected ? Color.white : Color.primary)
                .background(
                  selected ? Color.accentColor : Color.clear, in: RoundedRectangle(cornerRadius: 7)
                )
                .contentShape(Rectangle())
            }.buttonStyle(.plain).accessibilityAddTraits(selected ? .isSelected : [])
          }
        }.padding(10)
      }.frame(maxWidth: .infinity, maxHeight: .infinity)
      Divider()
      HStack(spacing: 12) {
        Button("New Group…", systemImage: "plus") { nameSheet(nil) }
        Spacer()
        if let group = current, let i = state.groups.firstIndex(of: group) {
          arrows(i, state.groups.count) { position in
            model.perform("edit_group", ["groupID": group.id, "position": position])
          }
          Button {
            edit.deleting = group
          } label: {
            Image(systemName: "trash")
          }
          .help("Delete group").accessibilityLabel("Delete group")
        }
      }.buttonStyle(.borderless).padding(14)
    }.frame(width: SuiteStyle.sidebar).background(.bar)
  }

  private var controls: some View {
    VStack(alignment: .leading, spacing: 12) {
      HStack {
        Text("Menu Bar").font(.title2.bold())
        Spacer()
        if state.enabled {
          Button(state.collapsed ? "Show Hidden Icons" : "Hide Icons") {
            model.perform("settings", ["collapsed": !state.collapsed])
          }.buttonStyle(.borderedProminent)
        } else {
          Button("Enable BentoBar") { model.perform("settings", ["enabled": true]) }.buttonStyle(
            .borderedProminent)
        }
      }
      VStack(alignment: .leading, spacing: 10) {
        Label(
          "Hold ⌘ and drag the │ divider to the left of the BentoBar control. Icons on the divider’s left hide together.",
          systemImage: "cursorarrow.motionlines"
        )
        .font(.callout).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
        HStack {
          Text("Hide again").fontWeight(.medium)
          Spacer()
          Stepper(
            value: Binding(get: { state.delay }, set: { model.perform("settings", ["delay": $0]) }),
            in: 0...120
          ) {
            Text(state.delay == 0 ? "Manually" : "After \(state.delay) sec").monospacedDigit()
          }.fixedSize()
        }
        Divider()
        HStack {
          Text("Shortcut style").fontWeight(.medium)
          Spacer()
          Picker(
            "Shortcut style",
            selection: Binding(
              get: { state.style }, set: { model.perform("settings", ["style": $0.rawValue]) })
          ) {
            Text("One menu").tag(BarState.Style.compact)
            Text("Names").tag(BarState.Style.names)
            Text("Icons").tag(BarState.Style.icons)
            Text("Both").tag(BarState.Style.both)
          }.labelsHidden().pickerStyle(.segmented).fixedSize()
        }
      }.padding(14).modifier(SuiteSurface())
    }
  }

  private func editor(_ group: BarGroup) -> some View {
    VStack(alignment: .leading, spacing: 10) {
      HStack(spacing: 8) {
        Menu {
          ForEach(BarGroup.symbols, id: \.self) { symbol in
            Button(symbol, systemImage: symbol) {
              model.perform("edit_group", ["groupID": group.id, "symbol": symbol])
            }
          }
        } label: {
          Image(systemName: group.symbol)
        }
        .frame(width: 48).help("Choose group icon")
        Text(group.name).font(.title3.bold()).lineLimit(1)
        Button {
          nameSheet(group)
        } label: {
          Image(systemName: "pencil")
        }
        .buttonStyle(.borderless).help("Rename group").accessibilityLabel("Rename group")
        Spacer()
        Toggle(
          "Visible",
          isOn: Binding(
            get: { group.visible },
            set: {
              model.perform("edit_group", ["groupID": group.id, "visible": $0])
            })
        ).toggleStyle(.switch).controlSize(.small)
        Button("Add Apps…", systemImage: "plus") {
          edit.search = ""
          edit.sheet = .apps(group)
        }
      }
      Text("Shortcuts open apps. Each app keeps its own original menu icon and controls.")
        .font(.callout).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
      if group.members.isEmpty {
        ContentUnavailableView(
          "No shortcuts yet", systemImage: "square.grid.2x2",
          description: Text("Choose Add Apps to fill this group.")
        )
        .frame(maxWidth: .infinity, maxHeight: .infinity).modifier(SuiteSurface())
      } else {
        ScrollView {
          LazyVStack(spacing: 0) {
            ForEach(Array(group.members.enumerated()), id: \.element.id) { i, member in
              if i > 0 { Divider().padding(.leading, 48) }
              memberRow(member, group, i)
            }
          }
        }.modifier(SuiteSurface())
      }
    }
  }

  private func memberRow(_ member: BarMember, _ group: BarGroup, _ index: Int) -> some View {
    let app = model.app(member.id)
    let ids = ["groupID": group.id, "bundleID": member.id]
    return HStack(spacing: 12) {
      if let app { appIcon(app) } else { Image(systemName: "questionmark.app").frame(width: 26) }
      Text(app?.name ?? member.id + " (unavailable)").lineLimit(1)
      Spacer()
      arrows(index, group.members.count) { position in
        model.perform(
          "edit_app", ["groupID": group.id, "bundleID": member.id, "position": position])
      }
      Button {
        model.perform(
          "edit_app", ["groupID": group.id, "bundleID": member.id, "visible": !member.visible])
      } label: {
        Image(systemName: member.visible ? "eye" : "eye.slash").frame(width: 20)
      }
      .help(member.visible ? "Hide shortcut" : "Show shortcut")
      .accessibilityLabel(member.visible ? "Hide shortcut" : "Show shortcut")
      Button {
        model.perform("remove_app", ids)
      } label: {
        Image(systemName: "minus.circle")
      }
      .help("Remove shortcut").accessibilityLabel("Remove shortcut")
    }.padding(12).buttonStyle(.borderless)
  }

  private func arrows(_ index: Int, _ count: Int, move: @escaping (Int) -> Void) -> some View {
    HStack(spacing: 10) {
      Button {
        move(index)
      } label: {
        Image(systemName: "chevron.up")
      }
      .disabled(index == 0).help("Move up").accessibilityLabel("Move up")
      Button {
        move(index + 2)
      } label: {
        Image(systemName: "chevron.down")
      }
      .disabled(index + 1 == count).help("Move down").accessibilityLabel("Move down")
    }
  }

  private func nameSheet(_ group: BarGroup?) {
    edit.name = group?.name ?? ""
    edit.sheet = .name(group)
  }

  private func nameDialog(_ group: BarGroup?) -> some View {
    VStack(alignment: .leading, spacing: 14) {
      Text(group == nil ? "New Shortcut Group" : "Rename Group").font(.title2.bold())
      TextField("Group name", text: $edit.name).textFieldStyle(.roundedBorder)
      if let notice = model.notice { Text(notice).foregroundStyle(.red) }
      HStack {
        Spacer()
        Button("Cancel") { edit.sheet = nil }.keyboardShortcut(.cancelAction)
        Button(group == nil ? "Create" : "Save") {
          if let group {
            model.perform("edit_group", ["groupID": group.id, "name": edit.name])
          } else {
            let answer = model.perform("create_group", ["name": edit.name])
            if let id = answer["groupID"] as? String { edit.selection = id }
          }
          if model.notice == nil { edit.sheet = nil }
        }.keyboardShortcut(.defaultAction)
      }
    }.padding(22).frame(width: 365)
  }

  private func appIcon(_ app: BarApp) -> some View {
    Image(nsImage: NSWorkspace.shared.icon(forFile: app.url.path)).resizable().frame(
      width: 26, height: 26)
  }

  private func appPicker(_ group: BarGroup) -> some View {
    let live = state.groups.first { $0.id == group.id }
    let filtered = model.apps.filter { $0.matches(edit.search) }
    return VStack(alignment: .leading, spacing: 12) {
      Text("Add Apps to \(live?.name ?? group.name)").font(.title2.bold()).lineLimit(1)
      TextField("Search apps or bundle IDs", text: $edit.search).textFieldStyle(.roundedBorder)
      List(filtered) { app in
        HStack {
          appIcon(app)
          VStack(alignment: .leading) {
            Text(app.name)
            Text(app.id).font(.caption).foregroundStyle(.secondary)
          }
          Spacer()
          if live?.members.contains(where: { $0.id == app.id }) == true {
            Label("Added", systemImage: "checkmark").foregroundStyle(.secondary)
          } else {
            Button("Add") { model.perform("add_app", ["groupID": group.id, "bundleID": app.id]) }
              .buttonStyle(.bordered).disabled(live == nil)
          }
        }.padding(.vertical, 3)
      }.overlay { if filtered.isEmpty { ContentUnavailableView.search(text: edit.search) } }
      if let notice = model.notice { Text(notice).foregroundStyle(.red) }
      HStack {
        Button("Refresh") { Task { await refreshApps() } }
        Spacer()
        Button("Done") { edit.sheet = nil }.keyboardShortcut(.defaultAction)
      }
    }.padding(20).frame(width: 460, height: 480)
  }
}
