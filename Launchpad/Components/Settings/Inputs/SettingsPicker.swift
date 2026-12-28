import SwiftUI

struct SettingsPicker<Value: Hashable & CaseIterable>: View where Value.AllCases: RandomAccessCollection {
   let title: String
   @Binding var selection: Value
   let label: (Value) -> String

   var body: some View {
      HStack {
         Text(title)
            .font(.headline)
         Spacer()
         Picker(title, selection: $selection) {
            ForEach(Value.allCases, id: \.self) { Text(label($0)).tag($0) }
         }
         .labelsHidden()
         .fixedSize()
      }
   }
}
