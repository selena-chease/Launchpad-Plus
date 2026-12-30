import SwiftUI

struct FolderDetailView: View {
   let folder: Folder
   let settings: LaunchpadSettings
   @ObservedObject var state: LauncherState
   let selectedIndex: Int?

   static func columns(for folder: Folder, settings: LaunchpadSettings) -> Int {
      min(settings.folderColumns, max(folder.apps.count, 3))
   }

   var body: some View {
      OverlayPanel(
         count: folder.apps.count, columns: Self.columns(for: folder, settings: settings), settings: settings,
         selectedId: selectedIndex.flatMap { folder.apps.indices.contains($0) ? folder.apps[$0].id : nil },
         header: {
            EditableName(name: folder.name, placeholder: L10n.untitledFolder) { name in
               var updated = folder
               updated.name = name
               AppManager.shared.updateFolder(updated)
               AppManager.shared.saveAppGridItems()
            }
         },
         content: { layout in
            ForEach(Array(folder.apps.enumerated()), id: \.element.id) { index, app in
               AppGridItemView(
                  item: .app(app), layout: layout, settings: settings,
                  isDropTarget: state.dropTarget == app.id && state.draggedItem == nil && state.draggedFolderApp == nil,
                  isSelected: index == selectedIndex, isEditMode: state.isEditMode
               )
               .opacity(state.draggedFolderApp?.id == app.id ? 0.4 : 1)
               .onTapGesture { AppLauncher.launch(path: app.path) }
               .contextMenu { ItemContextMenu(item: .app(app)) }
               .onDrag {
                  state.draggedFolderApp = app
                  GridDrop.watchDrag()
                  return GridDrop.provider(for: .app(app))
               }
               .onDrop(of: GridDrop.types, delegate: FolderDropDelegate(folder: folder, target: app))
               .frame(width: layout.cellWidth, height: layout.cellHeight)
            }
         }
      )
      .panelDrop(FolderDropDelegate(folder: folder))
      .background {
         Color.clear
            .contentShape(Rectangle())
            .onTapGesture { state.openFolder(nil) }
            .onDrop(of: GridDrop.types, delegate: RemoveFromFolderDropDelegate(folderId: folder.id))
      }
   }
}
