import AppKit

@MainActor
final class AppLauncher {
   static func launch(path: String) {
      launch(paths: [path])
   }

   static func launch(paths: [String]) {
      guard !paths.isEmpty else { return }
      AppManager.shared.incrementOpenCounts(forPaths: Set(paths))
      for path in paths {
         NSWorkspace.shared.openApplication(at: URL(fileURLWithPath: path), configuration: NSWorkspace.OpenConfiguration()) { _, error in
            report(error)
         }
      }
      exit()
   }

   static func open(files: [URL], withApp path: String) {
      NSWorkspace.shared.open(files, withApplicationAt: URL(fileURLWithPath: path), configuration: NSWorkspace.OpenConfiguration()) { _, error in
         report(error)
      }
      AppManager.shared.incrementOpenCount(forPath: path)
      exit()
   }

   private nonisolated static func report(_ error: Error?) {
      guard let message = error?.localizedDescription else { return }
      Task { @MainActor in
         LauncherState.shared.errorMessage = message
         LauncherWindowController.shared.show()
      }
   }

   static func exit() {
      LauncherWindowController.shared.hide()
   }
}
