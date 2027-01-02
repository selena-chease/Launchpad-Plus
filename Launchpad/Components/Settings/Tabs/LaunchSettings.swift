import SwiftUI

struct LaunchSettings: View {
   @Binding var settings: LaunchpadSettings

   var body: some View {
      SettingsCard(L10n.keysAndGestures) {
         HotKeyRecorder(hotKey: $settings.hotKey)
         SettingsToggle(L10n.useF4Key, isOn: $settings.useF4Key)
         if settings.useF4Key && !TriggerManager.hasAccessibilityPermission {
            SettingsRow(L10n.permissionNeeded, subtitle: L10n.accessibilityNeeded, subtitleColor: SettingsStyle.orangeText) {
               SettingsButton(L10n.allowAccess) { TriggerManager.requestAccessibilityPermission() }
            }
         }
         SettingsToggle(L10n.usePinchGesture, isOn: $settings.usePinchGesture)
      }

      SettingsCard(L10n.hotCorner) {
         SettingsPicker(L10n.hotCorner, selection: $settings.hotCorner) {
            options(HotCorner.allCases) {
               switch $0 {
               case .none: return L10n.cornerNone
               case .topLeft: return L10n.cornerTopLeft
               case .topRight: return L10n.cornerTopRight
               case .bottomLeft: return L10n.cornerBottomLeft
               case .bottomRight: return L10n.cornerBottomRight
               }
            }
         }
         if settings.hotCorner != .none {
            SettingsPicker(L10n.hotCornerModifier, selection: $settings.hotCornerModifier) {
               options(CornerModifier.allCases) {
                  switch $0 {
                  case .none: return L10n.modifierNone
                  case .command: return "⌘"
                  case .option: return "⌥"
                  case .control: return "⌃"
                  case .shift: return "⇧"
                  }
               }
            }
            if settings.hotCorner.conflictsWithSystem {
               Text(L10n.hotCornerConflict)
                  .font(.system(size: 11))
                  .foregroundStyle(SettingsStyle.orangeText)
            }
         }
      }

      SettingsCard(L10n.displayAndIcons) {
         SettingsPicker(L10n.launchScreen, selection: $settings.launchScreen) {
            options(LaunchScreen.allCases) {
               switch $0 {
               case .mouse: return L10n.screenMouse
               case .main: return L10n.screenMain
               case .dock: return L10n.screenDock
               }
            }
         }
         SettingsToggle(L10n.showMenuBarIcon, isOn: $settings.showMenuBarIcon)
         SettingsToggle(L10n.showDockIcon, isOn: $settings.showDockIcon)
         if settings.showDockIcon {
            SettingsPicker(L10n.dockMenu, selection: $settings.dockMenu) {
               options(DockMenuContent.allCases) {
                  switch $0 {
                  case .none: return L10n.dockMenuNone
                  case .recent: return L10n.dockMenuRecent
                  case .all: return L10n.dockMenuAll
                  }
               }
            }
         }
      }
   }

   private func options<Value: Hashable>(_ values: [Value], label: @escaping (Value) -> String) -> some View {
      ForEach(values, id: \.self) { Text(label($0)).tag($0) }
   }
}
