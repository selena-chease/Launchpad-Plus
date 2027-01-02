import SwiftUI
import AppKit

struct AppearanceSettings: View {
   @Binding var settings: LaunchpadSettings

   var body: some View {
      SettingsCard(L10n.color) {
         SettingsAccentPicker(
            title: L10n.accentColor,
            subtitle: settings.accentColor == nil ? L10n.accentFollowsSystem : L10n.accentHint,
            systemName: L10n.systemColor,
            selection: Binding(
               get: { AccentColor.hex(from: settings.accentColor) },
               set: { settings.accentColor = $0.map { AccentColor.text($0) } }
            )
         )
      }

      SettingsCard(L10n.appIcon) {
         SettingsIconPicker(selection: $settings.appIcon)
      }

      SettingsCard(L10n.background) {
         SettingsPicker(L10n.backgroundType, selection: $settings.backgroundType) {
            Text(L10n.backgroundDefault).tag(BackgroundType.default)
            Text(L10n.backgroundWallpaper).tag(BackgroundType.wallpaper)
            Text(L10n.backgroundCustom).tag(BackgroundType.custom)
         }
         if settings.backgroundType == .custom {
            SettingsRow(L10n.customImage, subtitle: imageStatus, subtitleColor: isImageMissing ? SettingsStyle.redText : SettingsStyle.secondary) {
               SettingsButton(L10n.chooseButton, action: selectImageFile)
            }
         }
         SettingsSlider(L10n.backgroundBlur, value: $settings.backgroundBlur, in: 0...30) { "\(Int(($0 / 30 * 100).rounded()))%" }
      }
   }

   private var isImageMissing: Bool {
      !settings.customBackgroundPath.isEmpty && !FileManager.default.fileExists(atPath: settings.customBackgroundPath)
   }

   private var imageStatus: String? {
      if isImageMissing { return L10n.imageNotFound }
      return settings.customBackgroundPath.isEmpty ? nil : (settings.customBackgroundPath as NSString).abbreviatingWithTildeInPath
   }

   private func selectImageFile() {
      let panel = NSOpenPanel()
      panel.message = L10n.selectImageMessage
      panel.allowsMultipleSelection = false
      panel.canChooseDirectories = false
      panel.canChooseFiles = true
      panel.allowedContentTypes = [.png, .jpeg, .heic, .bmp, .tiff]

      let response = panel.runModal()
      if response == .OK, let url = panel.url {
         DispatchQueue.main.async {
            settings.customBackgroundPath = url.path
         }
      }
   }
}
