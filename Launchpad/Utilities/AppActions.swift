import AppKit

/// Commands of the context menu
@MainActor
enum AppActions {
   static func showInFinder(_ app: AppInfo) {
      NSWorkspace.shared.activateFileViewerSelecting([URL(fileURLWithPath: app.path)])
      AppLauncher.exit()
   }

   static func getInfo(_ app: AppInfo) {
      let pasteboard = NSPasteboard.withUniqueName()
      pasteboard.writeObjects([URL(fileURLWithPath: app.path) as NSURL])
      if NSPerformService("Finder/Show Info", pasteboard) {
         AppLauncher.exit()
      } else {
         showInFinder(app)
      }
   }

   static func addToDock(_ app: AppInfo) {
      let dock = "com.apple.dock" as CFString, key = "persistent-apps" as CFString
      CFPreferencesAppSynchronize(dock)
      // Never replace a Dock whose contents couldn't be read
      guard let tiles = CFPreferencesCopyAppValue(key, dock) as? [[String: Any]],
            let updated = dockTiles(tiles, adding: app.path) else { return }
      CFPreferencesSetAppValue(key, updated as CFArray, dock)
      guard CFPreferencesAppSynchronize(dock) else { return }
      NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.dock").forEach { $0.terminate() }
   }

   /// Returns nil if the Dock already has the app
   static func dockTiles(_ tiles: [[String: Any]], adding path: String) -> [[String: Any]]? {
      let url = URL(fileURLWithPath: path, isDirectory: true).absoluteString
      let existing = tiles.compactMap { (($0["tile-data"] as? [String: Any])?["file-data"] as? [String: Any])?["_CFURLString"] as? String }
      guard !existing.contains(url) else { return nil }
      return tiles + [["tile-type": "file-tile", "tile-data": ["file-data": ["_CFURLString": url, "_CFURLStringType": 15]]]]
   }
}
