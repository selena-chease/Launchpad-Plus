import SwiftUI

struct LayoutSettings: View {
   @Binding var settings: LaunchpadSettings

   private var display: String { LauncherState.shared.displayName }
   private var hasOwnMargin: Bool { settings.displayMargins[display] != nil }

   var body: some View {
      SettingsCard(L10n.grid) {
         SettingsPicker(L10n.layoutMode, selection: $settings.layoutMode, isSegmented: true) {
            Text(L10n.layoutPaged).tag(LayoutMode.paged)
            Text(L10n.layoutScroll).tag(LayoutMode.scroll)
         }
         if settings.layoutMode == .paged {
            SettingsToggle(L10n.freeLayout, isOn: $settings.freeLayout)
         }
         SettingsGridSize(title: L10n.gridSize, columns: $settings.columns, rows: $settings.rows,
                          columnRange: LaunchpadSettings.columnRange, rowRange: LaunchpadSettings.rowRange)
         SettingsGridSize(title: L10n.folders, columns: $settings.folderColumns, rows: $settings.folderRows,
                          columnRange: LaunchpadSettings.folderColumnRange, rowRange: LaunchpadSettings.folderRowRange)
         SettingsGridSize(title: L10n.categories, columns: $settings.categoryColumns, rows: $settings.categoryRows,
                          columnRange: 2...4, rowRange: 2...4)
      }

      SettingsCard(L10n.iconsAndNames) {
         SettingsSlider(L10n.iconSize, value: $settings.iconSize, in: 50...200, step: 10) { "\(Int($0.rounded()))" }
         SettingsToggle(L10n.showLabels, isOn: $settings.showLabels)
         SettingsColorPicker(title: L10n.labelFontColor, hexColor: $settings.labelFontColor)
      }

      SettingsCard(L10n.windowAndMargin) {
         SettingsToggle(L10n.windowMode, isOn: $settings.windowMode)
         SettingsSlider(
            L10n.margin,
            subtitle: hasOwnMargin ? display : nil,
            value: Binding(
               get: { settings.margin(for: display) },
               set: { if hasOwnMargin { settings.displayMargins[display] = $0 } else { settings.margin = $0 } }
            ),
            in: 0...300,
            step: 10
         ) { "\(Int($0.rounded()))" }
         SettingsToggle(L10n.separateMargin, isOn: Binding(
            get: { hasOwnMargin },
            set: { settings.displayMargins[display] = $0 ? settings.margin : nil }
         ))
         SettingsSlider(L10n.transparency, value: $settings.transparency, in: 0...2, step: 0.1) { "\(Int(($0 * 100).rounded()))%" }
      }
   }
}
