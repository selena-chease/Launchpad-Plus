import SwiftUI

struct SearchResultsView: View {
   let apps: [AppInfo]
   let settings: LaunchpadSettings
   let layout: LayoutMetrics
   let selectedIndex: Int

   var body: some View {
      if apps.isEmpty {
         EmptySearchView()
      } else {
         ScrollViewReader { proxy in
            ScrollView(.vertical, showsIndicators: false) {
               let columns = min(apps.count, settings.columns)
               LazyVGrid(columns: GridLayoutUtility.createGridColumns(count: columns, cellWidth: layout.cellWidth, spacing: layout.hSpacing), spacing: 0) {
                  ForEach(Array(apps.enumerated()), id: \.element.id) { index, app in
                     AppGridItemView(item: .app(app), layout: layout, settings: settings, isSelected: index == selectedIndex)
                        .onTapGesture { AppLauncher.launch(path: app.path) }
                        .contextMenu { ItemContextMenu(item: .app(app)) }
                        .onDrag { GridDrop.provider(for: .app(app)) }
                        .frame(width: layout.cellWidth, height: layout.cellHeight)
                        .id(app.id)
                  }
               }
               .frame(maxWidth: .infinity)
               .padding(.horizontal, layout.hPadding)
               .padding(.vertical, layout.vPadding)
            }
            .background(EmptyArea(page: nil))
            .onChange(of: selectedIndex) { _, index in
               guard apps.indices.contains(index) else { return }
               withAnimation(LaunchpadConstants.easeInOutAnimation) { proxy.scrollTo(apps[index].id) }
            }
         }
      }
   }
}
