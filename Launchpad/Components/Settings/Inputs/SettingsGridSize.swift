import SwiftUI

/// The number of columns and rows of a grid, next to each other
struct SettingsGridSize: View {
   let title: String
   @Binding var columns: Int
   @Binding var rows: Int
   let columnRange: ClosedRange<Int>
   let rowRange: ClosedRange<Int>

   var body: some View {
      SettingsRow(title, subtitle: L10n.columnsByRows) {
         field(L10n.columns, $columns, columnRange)
         Text(verbatim: "×").foregroundStyle(SettingsStyle.secondary)
         field(L10n.rows, $rows, rowRange)
      }
   }

   private func field(_ name: String, _ value: Binding<Int>, _ range: ClosedRange<Int>) -> some View {
      HStack(spacing: 4) {
         TextField(name, value: Binding(get: { value.wrappedValue }, set: { value.wrappedValue = min(max($0, range.lowerBound), range.upperBound) }), format: .number)
            .textFieldStyle(.roundedBorder)
            .multilineTextAlignment(.trailing)
            .frame(width: 44)
            .accessibilityLabel("\(title): \(name)")
         Stepper("\(title): \(name)", value: value, in: range)
            .labelsHidden()
      }
      .help(name)
   }
}
