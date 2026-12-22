import AppKit

@MainActor final class BarMenus: NSObject, ObservableObject {
  private weak var model: BarModel?
  private var control: NSStatusItem?
  private var divider: NSStatusItem?
  private var slots: [NSStatusItem] = []
  private var showWindow: (() -> Void)?

  func connect(_ model: BarModel, show: @escaping () -> Void) {
    self.model = model
    showWindow = show
    model.changed = { [weak self] in self?.update() }
    update()
  }

  private func item(_ name: String) -> NSStatusItem {
    let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    item.autosaveName = "BarTrail." + name
    item.isVisible = true
    return item
  }

  private func update() {
    guard let model else { return }
    let state = model.state
    if control == nil { control = item("Control") }
    let menu = NSMenu()
    let symbol = state.collapsed ? "chevron.left.circle.fill" : "menubar.rectangle"
    control?.button?.image = NSImage(systemSymbolName: symbol, accessibilityDescription: "BentoBar")
    control?.button?.toolTip = "BentoBar"
    if state.enabled {
      add(
        state.collapsed ? "Show Hidden Icons" : "Hide Icons Left of Divider", to: menu,
        action: #selector(toggleIcons))
    } else {
      add("Enable BentoBar", to: menu, action: #selector(enable))
    }
    for group in state.visibleGroups {
      let row = NSMenuItem(title: group.name, action: nil, keyEquivalent: "")
      row.image = NSImage(systemSymbolName: group.symbol, accessibilityDescription: nil)
      row.submenu = shortcuts(group)
      menu.addItem(row)
    }
    menu.addItem(.separator())
    add("Open BentoBar…", to: menu, action: #selector(show))
    add("Quit BentoBar", to: menu, action: #selector(quit))
    control?.menu = menu

    // Each position owns its status item. Reordering changes the contents of those slots.
    let groups = state.separateMenus
    while slots.count > groups.count { NSStatusBar.system.removeStatusItem(slots.removeLast()) }
    while slots.count < groups.count { slots.append(item("Shortcut.\(slots.count)")) }
    for (slot, group) in zip(slots, groups.reversed()) {
      slot.button?.toolTip = group.name
      slot.button?.title = (state.style == .names || state.style == .both) ? group.name : ""
      slot.button?.image =
        (state.style == .icons || state.style == .both)
        ? NSImage(systemSymbolName: group.symbol, accessibilityDescription: group.name) : nil
      slot.button?.imagePosition = state.style == .both ? .imageLeading : (state.style == .icons ? .imageOnly : .noImage)
      slot.menu = shortcuts(group)
    }
    if !state.enabled {
      if let divider {
        divider.length = 16
        NSStatusBar.system.removeStatusItem(divider)
        self.divider = nil
      }
      return
    }
    if divider == nil { divider = item("Divider") }
    // Width alone moves items to the left. BentoBar never reads or clicks other apps’ menus.
    divider?.length = state.collapsed ? 10_000 : 16
    divider?.button?.title = state.collapsed ? "" : "│"
    divider?.button?.target = self
    divider?.button?.action = #selector(toggleIcons)
    divider?.button?.toolTip =
      state.collapsed
      ? "Show hidden icons" : "Command-drag to position. Click to hide icons on the left."
  }

  @discardableResult private func add(_ title: String, to menu: NSMenu, action: Selector)
    -> NSMenuItem
  {
    let row = menu.addItem(withTitle: title, action: action, keyEquivalent: "")
    row.target = self
    return row
  }

  private func shortcuts(_ group: BarGroup) -> NSMenu {
    let menu = NSMenu(title: group.name)
    for member in group.visibleMembers {
      guard let app = model?.app(member.id) else {
        menu.addItem(withTitle: member.id + " (unavailable)", action: nil, keyEquivalent: "")
        continue
      }
      let row = add(app.name, to: menu, action: #selector(openApp(_:)))
      row.representedObject = app.id
      let image = NSWorkspace.shared.icon(forFile: app.url.path)
      image.size = NSSize(width: 16, height: 16)
      row.image = image
    }
    if menu.items.isEmpty {
      menu.addItem(withTitle: "No visible shortcuts", action: nil, keyEquivalent: "")
    }
    menu.addItem(.separator())
    add("Manage Groups…", to: menu, action: #selector(show))
    return menu
  }

  @objc private func openApp(_ sender: NSMenuItem) {
    guard let id = sender.representedObject as? String, let app = model?.app(id),
      Bundle(url: app.url)?.bundleIdentifier == id
    else { return }
    NSWorkspace.shared.openApplication(at: app.url, configuration: .init()) { _, error in
      if let error { DispatchQueue.main.async { NSApp.presentError(error) } }
    }
  }
  @objc private func toggleIcons() {
    guard let model else { return }
    model.perform("settings", ["collapsed": !model.state.collapsed])
  }
  @objc private func enable() { model?.perform("settings", ["enabled": true]) }
  @objc private func show() { showWindow?() }
  @objc private func quit() { NSApp.terminate(nil) }
}
