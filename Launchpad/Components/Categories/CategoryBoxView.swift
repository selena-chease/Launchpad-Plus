import SwiftUI

struct CategoryBoxView: View {
   let category: Category
   let allApps: [AppInfo]
   let settings: LaunchpadSettings
   let width: CGFloat

   @Environment(\.colorScheme) private var colorScheme

   private var categoryApps: [AppInfo] {
      CategoryManager.shared.getAppsForCategory(category: category, from: allApps)
   }

   var body: some View {
      let categoryApps = self.categoryApps
      let previewApps = categoryApps.prefix(settings.categoryColumns * settings.categoryRows)

      return VStack(alignment: .leading, spacing: 12) {
         Text(category.name.isEmpty ? L10n.untitledCategory : category.name)
            .font(.system(size: 18, weight: .bold))
            .foregroundColor(.primary)
            .padding(.leading, 16)
            .padding(.top, 16)

         let layout = LayoutMetrics(cellWidth: (width - 32) / CGFloat(settings.categoryColumns), iconSize: settings.iconSize, showLabels: settings.showLabels)
         LazyVGrid(
            columns: GridLayoutUtility.createGridColumns(count: settings.categoryColumns, cellWidth: layout.cellWidth, spacing: 0),
            alignment: .leading,
            spacing: 0
         ) {
            ForEach(previewApps) { app in
               AppGridItemView(item: .app(app), layout: layout, settings: settings)
                  .onTapGesture { AppLauncher.launch(path: app.path) }
                  .contextMenu { ItemContextMenu(item: .app(app)) }
                  .onDrag { GridDrop.provider(for: .app(app)) }
                  .frame(width: layout.cellWidth, height: layout.cellHeight)
            }
         }
         .frame(height: layout.cellHeight * CGFloat(settings.categoryRows), alignment: .top)
         .padding(.horizontal, 16)
         .padding(.bottom, 16)
      }
      .background(
         RoundedRectangle(cornerRadius: 20)
            .fill(.regularMaterial.opacity(0.6 * settings.transparency))
            .overlay(
               RoundedRectangle(cornerRadius: 20)
                  .fill(
                     LinearGradient(
                        colors: [
                           Color.white.opacity((colorScheme == .dark ? 0.15 : 0.35) * settings.transparency),
                           Color.white.opacity(0.05 * settings.transparency),
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                     )
                  )
            )
      )
      .contentShape(Rectangle())
      .onTapGesture {
         if !categoryApps.isEmpty {
            LauncherState.shared.open(.category(category))
         }
      }
   }
}
