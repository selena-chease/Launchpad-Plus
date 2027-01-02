import SwiftUI

struct LocationsSettings: View {
   @Binding var settings: LaunchpadSettings
   private let settingsManager = SettingsManager.shared
   private let appManager = AppManager.shared
   @State private var newLocation: String = ""
   @State private var showingAlert = false
   @State private var alertMessage = ""
   @State private var customLocations: [String] = []
   
   var body: some View {
      Group {
         SettingsCard(L10n.addLocation) {
            HStack(spacing: 8) {
               TextField(L10n.locationPlaceholder, text: $newLocation)
                  .textFieldStyle(.roundedBorder)
                  .onSubmit(addLocation)
               SettingsButton(L10n.chooseButton, action: selectFolder)
               SettingsButton(L10n.addButton, action: addLocation)
                  .disabled(newLocation.isEmpty)
            }
         }
         SettingsCard(L10n.customLocations) {
            if customLocations.isEmpty {
               Text(L10n.noCustomLocations)
                  .font(.system(size: 13))
                  .foregroundStyle(SettingsStyle.secondary)
            }
            ForEach(Array(customLocations.enumerated()), id: \.offset) { index, location in
               HStack {
                  Text(location)
                     .font(.system(size: 13, weight: .medium))
                     .foregroundStyle(SettingsStyle.text)
                     .lineLimit(1)
                     .truncationMode(.middle)
                     .help(location)
                  Spacer()
                  SettingsIconButton(L10n.removeLocation, symbol: "trash", color: SettingsStyle.redText) { removeLocation(at: index) }
               }
            }
         }
         SettingsFootnote(L10n.locationsDescription)
      }
      .onAppear {
         refreshLocations()
      }
      .alert(L10n.invalidLocation, isPresented: $showingAlert) {
         Button(L10n.ok, role: .cancel) { }
      } message: {
         Text(alertMessage)
      }
   }
   
   private func refreshLocations() {
      customLocations = settingsManager.settings.customAppLocations
   }
   
   private func addLocation() {
      let entered = newLocation.trimmingCharacters(in: .whitespacesAndNewlines)
      guard !entered.isEmpty else { return }
      // Resolves ~ and removes a slash at the end
      let trimmedLocation = (entered as NSString).standardizingPath
      
      var isDirectory: ObjCBool = false
      let exists = FileManager.default.fileExists(atPath: trimmedLocation, isDirectory: &isDirectory)
      
      if !exists {
         alertMessage = L10n.locationDoesNotExist
         showingAlert = true
         return
      }
      
      if !isDirectory.boolValue {
         alertMessage = L10n.locationNotDirectory
         showingAlert = true
         return
      }
      
      if customLocations.contains(trimmedLocation) {
         alertMessage = L10n.locationAlreadyAdded
         showingAlert = true
         return
      }
      
      // Save directly to settings manager
      var updatedSettings = settingsManager.settings
      updatedSettings.customAppLocations.append(trimmedLocation)
      settingsManager.saveSettings(newSettings: updatedSettings)
      
      // Update local state and binding
      customLocations.append(trimmedLocation)
      settings.customAppLocations.append(trimmedLocation)
      
      // Reload apps to include new location
      reload()

      newLocation = ""
   }
   
   private func removeLocation(at index: Int) {
      // Save directly to settings manager
      var updatedSettings = settingsManager.settings
      updatedSettings.customAppLocations.remove(at: index)
      settingsManager.saveSettings(newSettings: updatedSettings)
      
      // Update local state and binding
      customLocations.remove(at: index)
      settings.customAppLocations.remove(at: index)
      
      // Reload apps to reflect removed location
      reload()
   }

   private func reload() {
      appManager.loadAppGridItems(appsPerPage: settingsManager.settings.appsPerPage)
      appManager.watchAppFolders()
   }
   
   private func selectFolder() {
      let panel = NSOpenPanel()
      panel.canChooseFiles = false
      panel.canChooseDirectories = true
      panel.allowsMultipleSelection = false
      panel.message = L10n.selectFolderMessage
      
      if panel.runModal() == .OK, let url = panel.url {
         newLocation = url.path
      }
   }
}
