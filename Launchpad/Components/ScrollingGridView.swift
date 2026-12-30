import SwiftUI

/// All pages below each other in one scrolling grid
struct ScrollingGridView: View {
   let pages: [[AppGridItem]]
   let layout: LayoutMetrics
   let settings: LaunchpadSettings
   @ObservedObject var state: LauncherState
   @ObservedObject private var categoryManager = CategoryManager.shared

   var body: some View {
      let items = pages.flatMap { $0 }
      ScrollViewReader { proxy in
         ScrollView(.vertical, showsIndicators: false) {
            VStack(spacing: 0) {
               Color.clear.frame(height: 1).id("top")
               if !categoryManager.categories.isEmpty {
                  CategoryPageView(allApps: items.flatMap(\.allApps), settings: settings, isScrollable: false)
               }
               LazyVGrid(columns: GridLayoutUtility.createGridColumns(count: settings.columns, cellWidth: layout.cellWidth, spacing: layout.hSpacing), spacing: 0) {
                  ForEach(items) { item in
                     InteractiveGridItem(
                        item: item, layout: layout, settings: settings,
                        isDropTarget: state.dropTarget == item.id && state.draggedItem?.id != item.id,
                        isSelected: state.selection.contains(item.id),
                        isDragged: state.draggedItem?.id == item.id,
                        isEditMode: state.isEditMode
                     )
                     .frame(width: layout.cellWidth, height: layout.cellHeight)
                  }
               }
               .padding(.horizontal, layout.hPadding)
               .padding(.vertical, layout.vPadding)
               Color.clear.frame(height: 1).id("bottom")
            }
            .background {
               EmptyArea(page: nil)
                  .onDrop(of: GridDrop.types, delegate: PageDropDelegate(page: max(pages.count - 1, 0)))
            }
         }
         .onChange(of: state.scrollTarget) { _, target in
            guard let target else { return }
            withAnimation(LaunchpadConstants.easeInOutAnimation) {
               switch target {
               case .top: proxy.scrollTo("top", anchor: .top)
               case .bottom: proxy.scrollTo("bottom", anchor: .bottom)
               case .item(let id): proxy.scrollTo(id)
               }
            }
            state.scrollTarget = nil
         }
         .onChange(of: state.openings) {
            if settings.resetOnRelaunch { proxy.scrollTo("top", anchor: .top) }
         }
      }
   }
}
