import SwiftUI

extension View {
   /// Liquid Glass on macOS 26 and later, a translucent material before that
   @ViewBuilder
   func glassPanel(cornerRadius: CGFloat, transparency: Double) -> some View {
      let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
      if #available(macOS 26.0, *) {
         glassEffect(.regular.tint(Color(.windowBackgroundColor).opacity(min(0.2 * transparency, 1))), in: shape)
      } else {
         background(shape.fill(.regularMaterial.opacity(min(0.75 * transparency, 1))))
            .overlay(shape.stroke(Color.white.opacity(0.2 * transparency), lineWidth: 1))
      }
   }
}
