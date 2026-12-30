import Foundation

struct NavigationHelper {
   enum Direction { case left, right, up, down }

   /// The next icon in a grid that may have empty cells. Returns nil if there is none in that direction.
   static func nextCell(from index: Int, _ direction: Direction, occupied: [Bool], columns: Int) -> Int? {
      guard occupied.indices.contains(index), columns > 0 else { return nil }
      let cells: StrideTo<Int>
      switch direction {
      case .left: cells = stride(from: index - 1, to: -1, by: -1)
      case .right: cells = stride(from: index + 1, to: occupied.count, by: 1)
      case .up: cells = stride(from: index - columns, to: -1, by: -columns)
      case .down: cells = stride(from: index + columns, to: occupied.count, by: columns)
      }
      if let next = cells.first(where: { occupied[$0] }) { return next }
      // The last row may be shorter than the others
      guard direction == .down, let last = occupied.lastIndex(of: true), last / columns > index / columns else { return nil }
      return last
   }

   static func navigateLeft(currentIndex: Int, itemCount: Int) -> Int {
      guard itemCount > 0 else { return currentIndex }

      if currentIndex > 0 {
         return currentIndex - 1
      } else {
         return itemCount - 1
      }
   }

   static func navigateRight(currentIndex: Int, itemCount: Int) -> Int {
      guard itemCount > 0 else { return currentIndex }

      if currentIndex < itemCount - 1 {
         return currentIndex + 1
      } else {
         return 0
      }
   }

   static func navigateUp(currentIndex: Int, itemCount: Int, columns: Int) -> Int {
      guard itemCount > 0, columns > 0 else { return currentIndex }

      let newIndex = currentIndex - columns
      if newIndex >= 0 {
         return newIndex
      } else {
         // Wrap to bottom row
         let lastRowStartIndex = (itemCount - 1) / columns * columns
         let columnOffset = currentIndex % columns
         return min(lastRowStartIndex + columnOffset, itemCount - 1)
      }
   }

   static func navigateDown(currentIndex: Int, itemCount: Int, columns: Int) -> Int {
      guard itemCount > 0, columns > 0 else { return currentIndex }

      let newIndex = currentIndex + columns
      if newIndex < itemCount {
         return newIndex
      } else {
         // Wrap to top row
         let columnOffset = currentIndex % columns
         return min(columnOffset, itemCount - 1)
      }
   }
}
