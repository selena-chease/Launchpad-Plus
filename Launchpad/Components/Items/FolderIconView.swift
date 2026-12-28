import AppKit
import SwiftUI

struct FolderIconView: View {
   let folder: Folder
   let layout: LayoutMetrics
   var scale: CGFloat = 1
   let transparency: Double
   var showLabel = true
   var labelColor = Color(nsColor: .labelColor)

   @Environment(\.colorScheme) private var theme

   private var name: String { folder.name.isEmpty ? L10n.untitledFolder : folder.name }

   var body: some View {
      VStack(spacing: LayoutMetrics.labelSpacing) {
         let side = layout.iconSize * LaunchpadConstants.folderSizeMultiplier
         let shape = RoundedRectangle(cornerRadius: side * 0.24, style: .continuous)
         let icon = side * 0.25, gap = side * 0.05

         // A plain fill: a live blur for every folder made page turns stutter
         shape
            .fill((theme == .dark ? Color.white.opacity(0.16) : Color.white.opacity(0.4)).opacity(min(transparency, 1)))
            .overlay(shape.strokeBorder(Color.white.opacity(0.18), lineWidth: 1))
            .overlay(alignment: .topLeading) {
               VStack(alignment: .leading, spacing: gap) {
                  ForEach(0..<3, id: \.self) { row in
                     HStack(spacing: gap) {
                        ForEach(folder.previewApps.dropFirst(row * 3).prefix(3)) { app in
                           Image(nsImage: app.icon).resizable().interpolation(.high).frame(width: icon, height: icon)
                        }
                     }
                  }
               }
               .padding((side - icon * 3 - gap * 2) / 2)
            }
            .frame(width: side, height: side)
            .frame(width: layout.iconSize, height: layout.iconSize)
            .scaleEffect(scale)

         if showLabel { ItemLabel(name: name, layout: layout, color: labelColor) }
      }
      .contentShape(Rectangle())
      .help(showLabel ? "" : name)
      .accessibilityElement(children: .ignore)
      .accessibilityLabel(name)
      .accessibilityAddTraits(.isButton)
   }
}
