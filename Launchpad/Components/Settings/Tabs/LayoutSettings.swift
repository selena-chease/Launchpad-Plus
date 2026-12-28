import SwiftUI

struct LayoutSettings: View {
   @Binding var settings: LaunchpadSettings

   private var display: String { LauncherState.shared.displayName }
   private var hasOwnMargin: Bool { settings.displayMargins[display] != nil }

   var body: some View {
      VStack(alignment: .leading, spacing: 20) {
         VStack(alignment: .leading, spacing: 12) {
            Text(L10n.layout)
               .font(.headline)
               .foregroundColor(.primary)

            SettingsPicker(title: L10n.layoutMode, selection: $settings.layoutMode) {
               switch $0 {
               case .paged: return L10n.layoutPaged
               case .scroll: return L10n.layoutScroll
               }
            }
            if settings.layoutMode == .paged {
               SettingsToggle(title: L10n.freeLayout, isOn: $settings.freeLayout)
            }
            SettingsToggle(title: L10n.windowMode, isOn: $settings.windowMode)
            SettingsToggle(title: L10n.showLabels, isOn: $settings.showLabels)

            HStack(spacing: 24) {
               SettingsNumberField(title: L10n.columns, value: $settings.columns, range: LaunchpadSettings.columnRange)
               SettingsNumberField(title: L10n.rows, value: $settings.rows, range: LaunchpadSettings.rowRange)
               SettingsNumberField(title: L10n.folderColumns, value: $settings.folderColumns, range: LaunchpadSettings.folderColumnRange)
               SettingsNumberField(title: L10n.folderRows, value: $settings.folderRows, range: LaunchpadSettings.folderRowRange)
            }
            HStack(spacing: 24) {
               SettingsNumberField(title: L10n.categoryColumns, value: $settings.categoryColumns, range: 2...4)
               SettingsNumberField(title: L10n.categoryRows, value: $settings.categoryRows, range: 2...4)
               Spacer()
               Spacer()
            }
            SettingsSlider(
               title: L10n.iconSize,
               value: $settings.iconSize,
               range: 50...200,
               step: 10,
               minLabel: L10n.number10,
               maxLabel: L10n.number200
            )

            SettingsSlider(
               title: hasOwnMargin ? "\(L10n.margin) – \(display)" : L10n.margin,
               value: Binding(
                  get: { settings.margin(for: display) },
                  set: { if hasOwnMargin { settings.displayMargins[display] = $0 } else { settings.margin = $0 } }
               ),
               range: 0...300,
               step: 10,
               minLabel: "0",
               maxLabel: "300"
            )
            SettingsToggle(title: L10n.separateMargin, isOn: Binding(
               get: { hasOwnMargin },
               set: { settings.displayMargins[display] = $0 ? settings.margin : nil }
            ))

            SettingsSlider(
               title: L10n.transparency,
               value: $settings.transparency,
               range: 0.0...2.0,
               step: 0.1,
               minLabel: "0%",
               maxLabel: "200%"
            )

            SettingsColorPicker(
               title: L10n.labelFontColor,
               hexColor: $settings.labelFontColor
            )
         }
      }
      .padding(.horizontal, 8)
   }
}
