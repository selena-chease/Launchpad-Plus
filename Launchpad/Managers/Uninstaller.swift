import AppKit

struct UninstallPlan: Identifiable {
   let id = UUID()
   let app: AppInfo
   let relatedFiles: [URL]
}

/// Moves an app and the files it left in the user's Library to the Trash. Nothing is deleted permanently.
@MainActor
enum Uninstaller {
   static func canUninstall(_ app: AppInfo) -> Bool {
      // Safari looks like a normal app, but is a link to the system volume
      !app.path.hasPrefix("/System/") && !(app.path as NSString).resolvingSymlinksInPath.hasPrefix("/System/") && app.path != Bundle.main.bundlePath
         && app.bundleId != Bundle.main.bundleIdentifier && FileManager.default.isDeletableFile(atPath: app.path)
   }

   static func plan(for app: AppInfo) -> UninstallPlan {
      let library = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library")
      return UninstallPlan(app: app, relatedFiles: relatedFiles(bundleId: app.bundleId, library: library))
   }

   /// Only files named exactly after the bundle identifier, so nothing of another app is ever included
   static func relatedFiles(bundleId: String, library: URL) -> [URL] {
      let allowed = CharacterSet.alphanumerics.union(CharacterSet(charactersIn: ".-_"))
      guard bundleId.split(separator: ".").count >= 2, !bundleId.contains(".."), !bundleId.hasPrefix("unknown.bundle."),
            bundleId.unicodeScalars.allSatisfy(allowed.contains) else { return [] }
      return [
         "Application Support/\(bundleId)", "Caches/\(bundleId)", "Containers/\(bundleId)", "HTTPStorages/\(bundleId)",
         "HTTPStorages/\(bundleId).binarycookies", "Logs/\(bundleId)", "Preferences/\(bundleId).plist",
         "Saved Application State/\(bundleId).savedState", "WebKit/\(bundleId)", "Application Scripts/\(bundleId)",
         "LaunchAgents/\(bundleId).plist"
      ].map { library.appendingPathComponent($0) }.filter { FileManager.default.fileExists(atPath: $0.path) }
   }

   static func uninstall(_ plan: UninstallPlan, includingRelatedFiles: Bool) {
      let state = LauncherState.shared
      guard !NSWorkspace.shared.runningApplications.contains(where: { $0.bundleURL?.path == plan.app.path }) else {
         state.errorMessage = String(format: L10n.uninstallRunning, plan.app.name)
         return
      }
      NSWorkspace.shared.recycle([URL(fileURLWithPath: plan.app.path)]) { _, error in
         let message = error?.localizedDescription
         Task { @MainActor in
            if let message {
               state.errorMessage = message
               return
            }
            AppManager.shared.loadAppGridItems(appsPerPage: SettingsManager.shared.settings.appsPerPage)
            AppManager.shared.saveAppGridItems(forgetting: [plan.app.path])
            // The leftovers only go once the app itself is gone
            if includingRelatedFiles && !plan.relatedFiles.isEmpty {
               NSWorkspace.shared.recycle(plan.relatedFiles) { _, error in
                  guard let message = error?.localizedDescription else { return }
                  Task { @MainActor in state.errorMessage = message }
               }
            }
         }
      }
   }
}
