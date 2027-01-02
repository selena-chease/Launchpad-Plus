import SwiftUI

struct FeaturesSettings: View {
   @Binding var settings: LaunchpadSettings

   var body: some View {
      SettingsCard(L10n.general) {
         SettingsToggle(L10n.startAtLogin, isOn: $settings.startAtLogin)
         SettingsToggle(L10n.showDock, isOn: $settings.showDock)
         SettingsToggle(L10n.closeOnEmptyClick, isOn: $settings.closeOnEmptyClick)
      }

      SettingsCard(L10n.searchPlaceholder) {
         SettingsToggle(L10n.resetOnRelaunch, isOn: $settings.resetOnRelaunch)
         SettingsToggle(L10n.showIconsInSearch, isOn: $settings.showIconsInSearch)
         SettingsToggle(L10n.showHiddenInSearch, isOn: $settings.showHiddenInSearch)
      }

      SettingsCard(L10n.animationAndScrolling) {
         SettingsToggle(L10n.enableIconAnimation, isOn: $settings.enableIconAnimation)
         SettingsSlider(L10n.dropAnimationDelay, value: $settings.dropDelay, in: 0...3, step: 0.1, label: seconds)
         SettingsSlider(L10n.pageScrollDebounce, value: $settings.scrollDebounceInterval, in: 0...3, step: 0.1, label: seconds)
         SettingsSlider(L10n.pageScrollThreshold, value: $settings.scrollActivationThreshold, in: 10...200, step: 10) { "\(Int($0.rounded()))" }
      }
   }

   private func seconds(_ value: Double) -> String {
      value.formatted(.number.precision(.fractionLength(1))) + " s"
   }
}
