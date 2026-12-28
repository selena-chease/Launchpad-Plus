import SwiftUI

struct CategoryDetailView: View {
   let category: Category
   let allApps: [AppInfo]
   let settings: LaunchpadSettings
   @ObservedObject var state: LauncherState
   @ObservedObject private var categoryManager = CategoryManager.shared

   private var current: Category {
      categoryManager.categories.first { $0.id == category.id } ?? category
   }

   var body: some View {
      let apps = categoryManager.getAppsForCategory(category: current, from: allApps)
      OverlayPanel(
         count: apps.count, columns: min(settings.folderColumns, max(apps.count, 3)), settings: settings,
         header: {
            EditableName(name: current.name, placeholder: L10n.untitledCategory) {
               categoryManager.renameCategory(category: current, newName: $0)
            }
         },
         content: { layout in
            ForEach(apps) { app in
               AppGridItemView(item: .app(app), layout: layout, settings: settings)
                  .onTapGesture { AppLauncher.launch(path: app.path) }
                  .contextMenu { ItemContextMenu(item: .app(app)) }
                  .onDrag { GridDrop.provider(for: .app(app)) }
                  .frame(width: layout.cellWidth, height: layout.cellHeight)
            }
         }
      )
      .background {
         Color.clear.contentShape(Rectangle()).onTapGesture(perform: dismiss)
      }
   }

   private func dismiss() {
      withAnimation(LaunchpadConstants.springAnimation) { state.selectedCategory = nil }
   }
}
