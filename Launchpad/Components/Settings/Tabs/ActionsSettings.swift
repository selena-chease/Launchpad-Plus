import SwiftUI
import UniformTypeIdentifiers

struct ActionsSettings: View {
   private let settingsManager = SettingsManager.shared
   private let appManager = AppManager.shared

   @State private var showingClearConfirmation = false
   @State private var showingImportAlert = false
   @State private var showingExportAlert = false
   @State private var alertTitle = ""
   @State private var alertMessage = ""

   var body: some View {
      Group {
         SettingsCard(L10n.layoutManagement) {
            SettingsRow(L10n.exportLayout) { SettingsButton(L10n.exportButton, action: exportLayout) }
            SettingsRow(L10n.importLayout) { SettingsButton(L10n.importButton, action: importLayout) }
            SettingsRow(L10n.importFromOldLaunchpad) { SettingsButton(L10n.importAction, action: importFromOldLaunchpad) }
            SettingsRow(L10n.reorganize) {
               Menu(L10n.chooseButton) { ReorganizeButtons() }
                  .tint(nil)
                  .fixedSize()
            }
            SettingsRow(L10n.clearAllApps, subtitle: L10n.clearAllAppsHint) {
               SettingsButton(L10n.clearButton, role: .destructive) { showingClearConfirmation = true }
            }
         }
         SettingsCard(L10n.applicationControl) {
            SettingsRow(L10n.refreshApps) { SettingsButton(L10n.refreshButton, action: refreshApps) }
            SettingsRow(L10n.forceQuit) { SettingsButton(L10n.quit, action: forceQuitApp) }
         }
      }
      .alert(L10n.clearAllAppsTitle, isPresented: $showingClearConfirmation) {
         Button(L10n.cancel, role: .cancel) { }
         Button(L10n.clear, role: .destructive) {
            clearAppGridItems()
         }
      } message: {
         Text(L10n.clearAllAppsMessage)
      }
      .alert(alertTitle, isPresented: $showingImportAlert) {
         Button(L10n.ok) { }
      } message: {
         Text(alertMessage)
      }
      .alert(alertTitle, isPresented: $showingExportAlert) {
         Button(L10n.ok) { }
      } message: {
         Text(alertMessage)
      }
   }

   private func exportLayout() {
      let panel = NSSavePanel()
      panel.allowedContentTypes = [.json]
      panel.nameFieldStringValue = "Launchpad Plus \(Date().formatted(.iso8601.year().month().day()))"
      guard panel.runModal() == .OK, let url = panel.url else { return }
      do {
         try appManager.exportBackup(to: url)
         alertTitle = L10n.exportSuccess
         alertMessage = url.path
      } catch {
         alertTitle = L10n.exportFailed
         alertMessage = error.localizedDescription
      }
      showingExportAlert = true
   }

   private func importLayout() {
      let panel = NSOpenPanel()
      panel.allowedContentTypes = [.json]
      panel.allowsMultipleSelection = false
      panel.directoryURL = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first
      guard panel.runModal() == .OK, let url = panel.url else { return }
      do {
         try appManager.importBackup(from: url, appsPerPage: settingsManager.settings.appsPerPage)
         alertTitle = L10n.importSuccess
         alertMessage = url.path
      } catch {
         alertTitle = L10n.importFailed
         alertMessage = error.localizedDescription
      }
      showingImportAlert = true
   }

   private func clearAppGridItems() {
      appManager.clearAppGridItems(appsPerPage: settingsManager.settings.appsPerPage)
   }
   
   private func refreshApps() {
      appManager.refreshApps(appsPerPage: settingsManager.settings.appsPerPage)
   }

   private func forceQuitApp() {
      NSApplication.shared.terminate(nil)
   }

   private func importFromOldLaunchpad() {
      let success = appManager.importFromOldLaunchpad(appsPerPage: settingsManager.settings.appsPerPage)
      if success {
         alertTitle = L10n.importSuccess
         alertMessage = L10n.importSuccessMessage
      } else {
         alertTitle = L10n.importFailed
         alertMessage = L10n.importFailedMessage
      }
      showingImportAlert = true
   }
}
