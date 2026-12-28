import SwiftUI

@main
struct LaunchpadApp: App {
   @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

   var body: some Scene {
      // The launcher window is managed by LauncherWindowController; an app needs at least one scene
      Settings { EmptyView() }
         .commands {
            CommandGroup(replacing: .appSettings) {
               Button(L10n.settingsMenu) { LauncherState.shared.showSettings = true }
                  .keyboardShortcut(",")
            }
         }
   }
}
