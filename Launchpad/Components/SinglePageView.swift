import SwiftUI

struct SinglePageView: View {
   let items: [AppGridItem]
   let page: Int
   let layout: LayoutMetrics
   let settings: LaunchpadSettings
   // Values instead of the state object: SwiftUI only redraws the page when one of its values changes
   let selection: Set<UUID>
   let dropTarget: UUID?
   let draggedId: UUID?
   let isEditMode: Bool

   private struct Cell: Identifiable {
      let id: String
      let slot: Int
      let item: AppGridItem?
   }

   private var cells: [Cell] {
      let arranged = settings.freeLayout ? GridEditor.arrange(items, capacity: settings.appsPerPage) : items
      return arranged.enumerated().map { Cell(id: $1?.id.uuidString ?? "empty-\($0)", slot: $0, item: $1) }
   }

   var body: some View {
      ZStack(alignment: .top) {
         EmptyArea(page: page)
            .onDrop(of: GridDrop.types, delegate: PageDropDelegate(page: page))

         LazyVGrid(columns: GridLayoutUtility.createGridColumns(count: settings.columns, cellWidth: layout.cellWidth, spacing: layout.hSpacing), spacing: 0) {
            ForEach(cells) { cell in
               ZStack {
                  if let item = cell.item {
                     InteractiveGridItem(
                        item: item, layout: layout, settings: settings,
                        isDropTarget: dropTarget == item.id && draggedId != item.id,
                        isSelected: selection.contains(item.id),
                        isDragged: draggedId == item.id,
                        isEditMode: isEditMode
                     )
                  } else {
                     EmptyArea(page: page)
                        .onDrop(of: GridDrop.types, delegate: PageDropDelegate(page: page, slot: cell.slot))
                  }
               }
               .frame(width: layout.cellWidth, height: layout.cellHeight)
            }
         }
         .padding(.horizontal, layout.hPadding)
         .padding(.vertical, layout.vPadding)
      }
   }
}
