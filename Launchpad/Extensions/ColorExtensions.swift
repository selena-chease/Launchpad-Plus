import SwiftUI

extension Color {
   /// Initialize a Color from a hex string (e.g., "FF5733" or "FFFFFF")
   init(hex: String) {
      let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
      var int: UInt64 = 0
      Scanner(string: hex).scanHexInt64(&int)
      let a, r, g, b: UInt64
      switch hex.count {
      case 3: // RGB (12-bit)
         (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
      case 6: // RGB (24-bit)
         (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
      case 8: // ARGB (32-bit)
         (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
      default:
         (a, r, g, b) = (255, 255, 255, 255)
      }
      
      self.init(
         .sRGB,
         red: Double(r) / 255,
         green: Double(g) / 255,
         blue:  Double(b) / 255,
         opacity: Double(a) / 255
      )
   }
   
   /// Convert a Color to hex string
   func toHex() -> String? {
      // Grays have only one component, and the color panel also returns colors of other color spaces
      guard let color = NSColor(self).usingColorSpace(.sRGB) else { return nil }
      func byte(_ component: CGFloat) -> Int { Int((min(max(component, 0), 1) * 255).rounded()) }
      let r = byte(color.redComponent), g = byte(color.greenComponent), b = byte(color.blueComponent)

      return String(format: "%02X%02X%02X", r, g, b)
   }
}
