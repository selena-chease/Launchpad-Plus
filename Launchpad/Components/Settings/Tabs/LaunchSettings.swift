import SwiftUI

struct LaunchSettings: View {
   @Binding var settings: LaunchpadSettings

   var body: some View {
      VStack(alignment: .leading, spacing: 14) {
         HotKeyRecorder(hotKey: $settings.hotKey)

         SettingsPicker(title: L10n.hotCorner, selection: $settings.hotCorner) {
            switch $0 {
            case .none: return L10n.cornerNone
            case .topLeft: return L10n.cornerTopLeft
            case .topRight: return L10n.cornerTopRight
            case .bottomLeft: return L10n.cornerBottomLeft
            case .bottomRight: return L10n.cornerBottomRight
            }
         }
         if settings.hotCorner != .none {
            SettingsPicker(title: L10n.hotCornerModifier, selection: $settings.hotCornerModifier) {
               switch $0 {
               case .none: return L10n.modifierNone
               case .command: return "⌘"
               case .option: return "⌥"
               case .control: return "⌃"
               case .shift: return "⇧"
               }
            }
            if settings.hotCorner.conflictsWithSystem {
               note(L10n.hotCornerConflict)
            }
         }

         SettingsToggle(title: L10n.useF4Key, isOn: $settings.useF4Key)
         if settings.useF4Key && !TriggerManager.hasAccessibilityPermission {
            HStack {
               note(L10n.accessibilityNeeded)
               Spacer()
               Button(L10n.allowAccess) { TriggerManager.requestAccessibilityPermission() }
            }
         }
         SettingsToggle(title: L10n.usePinchGesture, isOn: $settings.usePinchGesture)

         Divider()

         SettingsPicker(title: L10n.launchScreen, selection: $settings.launchScreen) {
            switch $0 {
            case .mouse: return L10n.screenMouse
            case .main: return L10n.screenMain
            case .dock: return L10n.screenDock
            }
         }
         SettingsToggle(title: L10n.showMenuBarIcon, isOn: $settings.showMenuBarIcon)
         SettingsToggle(title: L10n.showDockIcon, isOn: $settings.showDockIcon)
         if settings.showDockIcon {
            SettingsPicker(title: L10n.dockMenu, selection: $settings.dockMenu) {
               switch $0 {
               case .none: return L10n.dockMenuNone
               case .recent: return L10n.dockMenuRecent
               case .all: return L10n.dockMenuAll
               }
            }
         }
      }
      .padding(.horizontal, 8)
   }

   private func note(_ text: String) -> some View {
      Label(text, systemImage: "exclamationmark.triangle")
         .font(.caption)
         .foregroundColor(.orange)
   }
}
