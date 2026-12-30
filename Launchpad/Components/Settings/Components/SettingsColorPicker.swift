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
      HStack(spacing: 12) {
         Text(title)
            .font(.system(size: 13))
            .foregroundColor(.secondary)
            .frame(width: 140, alignment: .leading)
         
         ColorPicker("", selection: selectedColor, supportsOpacity: false)
            .labelsHidden()
         
         Text(hexColor.map { "#\($0)" } ?? L10n.automatic)
            .font(.system(size: 12, design: .monospaced))
            .foregroundColor(.secondary)
            .frame(width: 90, alignment: .leading)
         
         Button(action: {
            hexColor = nil
         }) {
            Image(systemName: "xmark.circle.fill")
               .foregroundColor(.secondary)
               .opacity(hexColor == nil ? 0.3 : 1.0)
         }
         .buttonStyle(.plain)
         .disabled(hexColor == nil)
         .help(L10n.resetToDefaults)
      }
      .padding(.vertical, 4)
   }
}
