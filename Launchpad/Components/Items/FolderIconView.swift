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
   private var side: CGFloat { layout.iconSize * LaunchpadConstants.folderSizeMultiplier }

   private var fillColor: Color {
      let baseOpacity: Double = theme == .dark ? 0.16 : 0.4
      return Color.white.opacity(baseOpacity).opacity(min(transparency, 1))
   }

   private func apps(inRow row: Int) -> [AppInfo] {
      Array(folder.previewApps.dropFirst(row * 3).prefix(3))
   }

   private var previewGrid: some View {
      let icon: CGFloat = side * 0.25
      let gap: CGFloat = side * 0.05
      let inset: CGFloat = (side - icon * 3 - gap * 2) / 2

      return VStack(alignment: .leading, spacing: gap) {
         ForEach(0..<3, id: \.self) { row in
            HStack(spacing: gap) {
               ForEach(apps(inRow: row)) { app in
                  Image(nsImage: app.icon)
                     .resizable()
                     .interpolation(.high)
                     .frame(width: icon, height: icon)
               }
            }
         }
      }
      .padding(inset)
   }

   private var folderTile: some View {
      let shape = RoundedRectangle(cornerRadius: side * 0.24, style: .continuous)

      // A plain fill: a live blur for every folder made page turns stutter
      return shape
         .fill(fillColor)
         .overlay(shape.strokeBorder(Color.white.opacity(0.18), lineWidth: 1))
         .overlay(alignment: .topLeading) { previewGrid }
         .frame(width: side, height: side)
         .frame(width: layout.iconSize, height: layout.iconSize)
         .scaleEffect(scale)
   }

   var body: some View {
      VStack(spacing: LayoutMetrics.labelSpacing) {
         folderTile

         if showLabel { ItemLabel(name: name, layout: layout, color: labelColor) }
      }
      .contentShape(Rectangle())
      .help(showLabel ? "" : name)
      .accessibilityElement(children: .ignore)
      .accessibilityLabel(name)
      .accessibilityAddTraits(.isButton)
   }
}
