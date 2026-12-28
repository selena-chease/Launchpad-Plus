import SwiftUI

struct CategoryPageView: View {
   let allApps: [AppInfo]
   let settings: LaunchpadSettings
   var isScrollable = true

   @ObservedObject private var categoryManager = CategoryManager.shared
   @State private var width: CGFloat = 0

   private let spacing: CGFloat = 28

   var body: some View {
      if categoryManager.categories.isEmpty {
         EmptyCategoriesView()
            .contentShape(Rectangle())
            .background(EmptyArea(page: nil))
      } else if isScrollable {
         ScrollView(.vertical, showsIndicators: false) { boxes }
            .scrollBounceBehavior(.basedOnSize)
            .background(EmptyArea(page: nil))
      } else {
         boxes
      }
   }

   private var boxes: some View {
      let columns = max(1, Int(width) / LaunchpadConstants.categoryBoxSize)
      let boxWidth = max((width - spacing * CGFloat(columns - 1)) / CGFloat(columns), 1)
      return LazyVGrid(columns: GridLayoutUtility.createGridColumns(count: columns, cellWidth: boxWidth, spacing: spacing), spacing: spacing) {
         if width > 0 {
            ForEach(categoryManager.categories) { category in
               CategoryBoxView(category: category, allApps: allApps, settings: settings, width: boxWidth)
            }
         }
      }
      .frame(maxWidth: .infinity)
      .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width = $0 }
      .padding(.horizontal, 48)
      .padding(.vertical, 24)
   }
}
