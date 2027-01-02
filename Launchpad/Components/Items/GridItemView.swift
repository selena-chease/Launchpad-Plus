import SwiftUI

/// An app or folder in its grid cell. Hovering is kept here, so that moving the pointer only redraws one item.
struct AppGridItemView: View {
   let item: AppGridItem
   let layout: LayoutMetrics
   let settings: LaunchpadSettings
   var isDropTarget = false
   var isSelected = false
   var isEditMode = false

   @State private var isHovered = false
   @State private var isJiggling = false

   var body: some View {
      Group {
         switch item {
         case .app(let app):
            AppIconView(app: app, layout: layout, scale: scale, showLabel: settings.showLabels, labelColor: settings.labelColor)
         case .folder(let folder):
            FolderIconView(folder: folder, layout: layout, scale: scale, transparency: settings.transparency, showLabel: settings.showLabels, labelColor: settings.labelColor)
         case .category:
            EmptyView()
         }
      }
      .overlay(alignment: .topLeading) {
         if isEditMode, case .app(let app) = item, Uninstaller.canUninstall(app) {
            Button { LauncherState.shared.uninstallPlan = Uninstaller.plan(for: app) } label: {
               Image(systemName: "xmark.circle.fill")
                  .font(.system(size: 20))
                  .symbolRenderingMode(.palette)
                  .foregroundStyle(.white, .gray)
            }
            .buttonStyle(.plain)
            .help(L10n.uninstallMenu)
         }
      }
      .padding(4)
      .background(
         RoundedRectangle(cornerRadius: 14, style: .continuous)
            .fill(SettingsStyle.accent.opacity(isSelected ? 0.35 : 0))
      )
      .rotationEffect(.degrees(isJiggling ? LaunchpadConstants.jiggleRotation / 2 : 0))
      .animation(isEditMode ? LaunchpadConstants.jiggleAnimation : .default, value: isJiggling)
      .animation(LaunchpadConstants.springAnimation, value: scale)
      .onAppear { isJiggling = isEditMode }
      .onChange(of: isEditMode) { isJiggling = $1 }
      .onHover { hovering in
         isHovered = hovering
         let state = LauncherState.shared
         if hovering { state.hoveredItem = item.id } else if state.hoveredItem == item.id { state.hoveredItem = nil }
      }
      // A hidden or moved item doesn't report that the pointer left it
      .onDisappear {
         if LauncherState.shared.hoveredItem == item.id { LauncherState.shared.hoveredItem = nil }
      }
   }

   private var scale: CGFloat {
      if isDropTarget { return LaunchpadConstants.folderCreationScale }
      return isHovered && settings.enableIconAnimation ? LaunchpadConstants.hoveredItemScale : 1
   }
}

/// A grid item with everything that can be done to it: open, select, drag, drop and context menu
struct InteractiveGridItem: View {
   let item: AppGridItem
   let layout: LayoutMetrics
   let settings: LaunchpadSettings
   let isDropTarget: Bool
   let isSelected: Bool
   let isDragged: Bool
   let isEditMode: Bool

   var body: some View {
      AppGridItemView(item: item, layout: layout, settings: settings, isDropTarget: isDropTarget, isSelected: isSelected, isEditMode: isEditMode)
         .opacity(isDragged ? 0.4 : 1)
         .onTapGesture {
            let state = LauncherState.shared
            if NSEvent.modifierFlags.contains(.command) {
               state.toggleSelection(item.id)
            } else {
               state.selection = []
               state.open(item)
            }
         }
         .contextMenu { ItemContextMenu(item: item, isInGrid: true) }
         .onDrag {
            LauncherState.shared.draggedItem = item
            GridDrop.watchDrag()
            return GridDrop.provider(for: item)
         } preview: {
            AppGridItemView(item: item, layout: layout, settings: settings)
               .overlay(alignment: .topTrailing) {
                  let count = LauncherState.shared.affectedIds(for: item.id).count
                  if count > 1 {
                     Text("\(count)").font(.caption.bold()).foregroundColor(.white).padding(6).background(Circle().fill(.red))
                  }
               }
         }
         .onDrop(of: GridDrop.types, delegate: ItemDropDelegate(item: item))
   }
}

extension LauncherState {
   func open(_ item: AppGridItem) {
      switch item {
      case .app(let app): AppLauncher.launch(path: app.path)
      case .folder(let folder): openFolder(folder.id)
      case .category(let category): withAnimation(LaunchpadConstants.springAnimation) { selectedCategory = category }
      }
   }
}

extension LaunchpadSettings {
   var labelColor: Color {
      labelFontColor.map { Color(hex: $0) } ?? Color(nsColor: .labelColor)
   }
}
