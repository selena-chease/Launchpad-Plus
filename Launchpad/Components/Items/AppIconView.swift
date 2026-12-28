import AppKit
import SwiftUI

struct AppIconView: View {
   let app: AppInfo
   let layout: LayoutMetrics
   var scale: CGFloat = 1
   var showLabel = true
   var labelColor = Color(nsColor: .labelColor)

   var body: some View {
      VStack(spacing: LayoutMetrics.labelSpacing) {
         Image(nsImage: app.icon)
            .resizable()
            .interpolation(.high)
            .aspectRatio(contentMode: .fit)
            .frame(width: layout.iconSize, height: layout.iconSize)
            .scaleEffect(scale)

         if showLabel { ItemLabel(name: app.name, layout: layout, color: labelColor) }
      }
      .contentShape(Rectangle())
      .help(showLabel ? "" : app.name)
      .accessibilityElement(children: .ignore)
      .accessibilityLabel(app.name)
      .accessibilityAddTraits(.isButton)
   }
}

struct ItemLabel: View {
   let name: String
   let layout: LayoutMetrics
   let color: Color

   @Environment(\.colorScheme) private var theme

   var body: some View {
      Text(name)
         .font(.system(size: layout.fontSize))
         .foregroundColor(color)
         // Keeps the light text of dark mode readable on bright pictures
         .shadow(color: .black.opacity(theme == .dark ? 0.6 : 0), radius: 2, y: 1)
         .lineLimit(1)
         .truncationMode(.tail)
         .frame(maxWidth: layout.cellWidth)
   }
}
