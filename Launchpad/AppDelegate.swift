import AppKit
import Carbon.HIToolbox

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
   private var windowController: LauncherWindowController { .shared }

   func applicationDidFinishLaunching(_ notification: Notification) {
      let settings = SettingsManager.shared.settings
      _ = IconCacheManager.shared.setIconSize(settings.iconSize)
      AppManager.shared.loadAppGridItems(appsPerPage: settings.appsPerPage)
      windowController.setup()
      Self.applySettings()

      NSWorkspace.shared.notificationCenter.addObserver(self, selector: #selector(applicationActivated), name: NSWorkspace.didActivateApplicationNotification, object: nil)

      // Stay in the background when macOS starts the app at login
      let event = NSAppleEventManager.shared().currentAppleEvent
      let atLogin = event?.eventID == kAEOpenApplication && event?.paramDescriptor(forKeyword: keyAEPropData)?.enumCodeValue == keyAELaunchedAsLogInItem
      if atLogin { NSApp.hide(nil) } else { windowController.show() }
   }

   /// Applies everything outside of the launcher window's content
   static func applySettings() {
      let settings = SettingsManager.shared.settings
      AccentColor.shared.custom = AccentColor.hex(from: settings.accentColor)
      settings.appIcon.apply()
      LauncherWindowController.shared.applySettings()
      MenuController.shared.apply(settings)
      TriggerManager.shared.apply(settings)
      AppManager.shared.watchAppFolders()
   }

   @objc private func applicationActivated(_ notification: Notification) {
      let app = notification.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication
      if app?.processIdentifier == ProcessInfo.processInfo.processIdentifier {
         windowController.appWasActivated()
      } else {
         windowController.otherAppWasActivated()
      }
   }

   func applicationDidBecomeActive(_ notification: Notification) {
      // The permission for the F4 key may have been granted in the meantime
      TriggerManager.shared.apply(SettingsManager.shared.settings)
      windowController.cameToFront()
   }

   func applicationDidHide(_ notification: Notification) {
      LauncherState.shared.clearTransientState()
   }

   func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
      if !windowController.isVisible {
         windowController.show()
      } else if windowController.shownAt.timeIntervalSinceNow < -0.5 {
         // The same click may already have opened the launcher
         AppLauncher.exit()
      }
      return true
   }

   func applicationDockMenu(_ sender: NSApplication) -> NSMenu? {
      MenuController.shared.dockMenu()
   }

   func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
      false
   }
}
