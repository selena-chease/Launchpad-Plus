import AppKit
import SwiftUI

/// Sizes of one grid. Icons shrink to fit their cell, so rows never overlap or get cut off.
struct LayoutMetrics: Equatable {
   let hPadding: CGFloat
   let vPadding: CGFloat
   let hSpacing: CGFloat
   let cellWidth: CGFloat
   let cellHeight: CGFloat
   let iconSize: CGFloat
   let fontSize: CGFloat

   static let labelSpacing: CGFloat = 6

   init(size: CGSize, columns: Int, rows: Int, iconSize: Double, margin: Double = 0.0, showLabels: Bool = true) {
      let columns = CGFloat(max(columns, 1)), rows = CGFloat(max(rows, 1))

      // Never let the margin eat more than half of the width
      hPadding = min(max(margin, 0), max(size.width * 0.25, 0))
      vPadding = max(size.height * 0.02, 0)
      hSpacing = min(max(size.width * 0.008, 0), 16)
      cellWidth = max((size.width - hPadding * 2 - hSpacing * (columns - 1)) / columns, 1)
      cellHeight = max((size.height - vPadding * 2) / rows, 1)

      let font = Self.fontSize(icon: iconSize)
      let label = showLabels ? Self.labelHeight(font: font) + Self.labelSpacing : 0
      let fitted = min(iconSize, cellWidth * 0.86, (cellHeight - label) * 0.92)
      self.iconSize = max(fitted, 16)
      fontSize = Self.fontSize(icon: self.iconSize)
   }

   /// Grid with content-sized cells, for folders and category boxes
   init(cellWidth: CGFloat, iconSize: Double, showLabels: Bool = true) {
      hPadding = 0
      vPadding = 0
      hSpacing = 0
      self.cellWidth = max(cellWidth, 1)
      self.iconSize = max(min(iconSize, self.cellWidth * 0.8), 16)
      fontSize = Self.fontSize(icon: self.iconSize)
      cellHeight = self.iconSize * 1.2 + (showLabels ? Self.labelHeight(font: fontSize) + Self.labelSpacing : 0)
   }

   private static func fontSize(icon: CGFloat) -> CGFloat {
      min(max(icon * 0.13, 11), 16)
   }

   private static func labelHeight(font: CGFloat) -> CGFloat {
      font * 1.3
   }
}
