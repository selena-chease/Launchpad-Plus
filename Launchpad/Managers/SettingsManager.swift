import Foundation

@MainActor
final class SettingsManager: ObservableObject {
   static let shared = SettingsManager()

   @Published var settings: LaunchpadSettings = LaunchpadSettings()

   private let userDefaults = UserDefaults.standard
   private let settingsKey = "LaunchpadSettings"

   private init() {
      loadSettings()
   }

   func saveSettings(newSettings: LaunchpadSettings) {
      settings = newSettings.clamped()

      guard let data = try? JSONEncoder().encode(settings) else { return }
      print("Save settings.")
      userDefaults.set(data, forKey: settingsKey)
   }

   private func loadSettings() {
      print("Load settings.")
      guard let data = UserDefaults.standard.data(forKey: settingsKey) else {
         print("No saved settings found.")
         return
      }

      do {
         settings = try LaunchpadSettings.decode(from: data)
         print("Loaded settings.")
      } catch {
         print("Failed to load settings: \(error)")
      }
   }

   func resetToDefaults() -> LaunchpadSettings {
      // Preserve product key and custom locations
      settings = LaunchpadSettings(productKey: settings.productKey, customAppLocations: settings.customAppLocations)
      return settings
   }
}
