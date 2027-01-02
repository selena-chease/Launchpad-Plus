import SwiftUI

struct SettingsColorPicker: View {
   let title: String
   @Binding var hexColor: String?

   /// Without a color of its own the text follows light and dark mode
   private var selectedColor: Binding<Color> {
      Binding(
         get: { hexColor.map { Color(hex: $0) } ?? Color(nsColor: .labelColor) },
         set: { if let hex = $0.toHex() { hexColor = hex } }
      )
   }

   var body: some View {
      SettingsRow(title, subtitle: hexColor.map { "#\($0)" } ?? L10n.automatic) {
         if hexColor != nil {
            SettingsIconButton(L10n.resetToDefaults, symbol: "xmark.circle.fill") { hexColor = nil }
         }
         ColorPicker(title, selection: selectedColor, supportsOpacity: false)
            .labelsHidden()
      }
   }
}
