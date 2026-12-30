import AppKit

/// The menu bar icon and the menu of the Dock icon
@MainActor
final class MenuController: NSObject {
   static let shared = MenuController()

   private var statusItem: NSStatusItem?

   func apply(_ settings: LaunchpadSettings) {
      // Without a Dock icon this is the only way to reach the settings
      let visible = settings.showMenuBarIcon || !settings.showDockIcon
      if visible, statusItem == nil {
         let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
         item.button?.image = NSImage(systemSymbolName: "square.grid.3x3.fill", accessibilityDescription: "Launchpad Plus")
         let menu = NSMenu()
         menu.addItem(command(L10n.openLauncher, #selector(openLauncher)))
         menu.addItem(command(L10n.settingsMenu, #selector(openSettings)))
         menu.addItem(command(L10n.refreshApps, #selector(refresh)))
         menu.addItem(.separator())
         menu.addItem(command(L10n.quit, #selector(quit)))
         item.menu = menu
         statusItem = item
      } else if !visible, let item = statusItem {
         NSStatusBar.system.removeStatusItem(item)
         statusItem = nil
      }
   }

   func dockMenu() -> NSMenu {
      let menu = NSMenu()
      let apps = AppManager.shared.allApps
      let shown: [AppInfo]
      switch SettingsManager.shared.settings.dockMenu {
      case .none:
         shown = []
      case .recent:
         shown = Array(apps.filter { $0.lastOpenedDate != nil }.sorted { $0.lastOpenedDate! > $1.lastOpenedDate! }.prefix(10))
      case .all:
         shown = apps.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
      }
      for app in shown {
         let item = command(app.name, #selector(launchApp))
         item.representedObject = app.path
         let icon = app.icon.copy() as? NSImage
         icon?.size = NSSize(width: 16, height: 16)
         item.image = icon
         menu.addItem(item)
      }
      if !shown.isEmpty { menu.addItem(.separator()) }
      menu.addItem(command(L10n.settingsMenu, #selector(openSettings)))
      return menu
   }

   private func command(_ title: String, _ action: Selector) -> NSMenuItem {
      let item = NSMenuItem(title: title, action: action, keyEquivalent: "")
      item.target = self
      return item
   }

   @objc private func openLauncher() { LauncherWindowController.shared.show() }

   @objc private func openSettings() {
      LauncherWindowController.shared.show()
      LauncherState.shared.showSettings = true
   }

   @objc private func refresh() {
      AppManager.shared.refreshApps(appsPerPage: SettingsManager.shared.settings.appsPerPage)
   }

   @objc private func quit() { NSApp.terminate(nil) }

   @objc private func launchApp(_ sender: NSMenuItem) {
      if let path = sender.representedObject as? String { AppLauncher.launch(path: path) }
   }
}
