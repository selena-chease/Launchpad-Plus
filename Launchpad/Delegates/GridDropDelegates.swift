import SwiftUI
import UniformTypeIdentifiers

@MainActor
enum GridDrop {
   /// Apps are dragged as file URLs, which the Dock and Finder understand too
   static let types: [UTType] = [.fileURL]

   static var state: LauncherState { .shared }
   static var settings: LaunchpadSettings { SettingsManager.shared.settings }
   static var canEdit: Bool { AppManager.shared.sortOrder == .defaultLayout }
   static var usesSlots: Bool { settings.freeLayout && settings.layoutMode == .paged }

   static func edit(_ change: (inout [[AppGridItem]]) -> Void) {
      withAnimation(LaunchpadConstants.dragDropAnimation) {
         AppManager.shared.edit(appsPerPage: settings.appsPerPage, change)
      }
      state.currentPage = min(state.currentPage, AppManager.shared.pages.count)
   }

   static func provider(for item: AppGridItem) -> NSItemProvider {
      switch item {
      case .app(let app): return NSItemProvider(object: URL(fileURLWithPath: app.path) as NSURL)
      case .folder, .category:
         // Something of the accepted type that no other app can do anything with
         let provider = NSItemProvider()
         provider.registerDataRepresentation(forTypeIdentifier: UTType.fileURL.identifier, visibility: .ownProcess) { completion in
            completion(Data(), nil)
            return nil
         }
         return provider
      }
   }

   private static var dragWatcher: Task<Void, Never>?

   /// SwiftUI doesn't tell when a drag ends outside of the drop targets, so wait for the mouse button
   static func watchDrag() {
      dragWatcher?.cancel()
      dragWatcher = Task { @MainActor in
         repeat {
            try? await Task.sleep(for: .seconds(0.3))
            if Task.isCancelled { return }
         } while NSEvent.pressedMouseButtons & 1 != 0
         state.endDrag()
         // Removes a page that was added for the drag but not used, and keeps the order reached
         if canEdit { edit { _ in } }
      }
   }

   static func open(_ info: DropInfo, withApp path: String) {
      let providers = info.itemProviders(for: types)
      Task { @MainActor in
         var urls: [URL] = []
         for provider in providers {
            if let url = await loadURL(provider) { urls.append(url) }
         }
         if !urls.isEmpty { AppLauncher.open(files: urls, withApp: path) }
      }
   }

   private static func loadURL(_ provider: NSItemProvider) async -> URL? {
      await withCheckedContinuation { continuation in
         _ = provider.loadObject(ofClass: URL.self) { url, _ in continuation.resume(returning: url) }
      }
   }

   /// Runs the action if the pointer is still on the same target after the delay
   static func afterHovering(on target: UUID, for delay: Double, _ action: @escaping @MainActor () -> Void) {
      Task { @MainActor in
         try? await Task.sleep(for: .seconds(delay))
         if state.dropTarget == target { action() }
      }
   }
}

/// Dropping on an app or folder of the grid
struct ItemDropDelegate: DropDelegate {
   let item: AppGridItem

   func dropEntered(info: DropInfo) {
      let state = GridDrop.state
      state.dropTarget = item.id

      if item.isFolder {
         // Folders open when hovered, for apps and for files from other applications
         if state.draggedItem?.isFolder != true {
            GridDrop.afterHovering(on: item.id, for: LaunchpadConstants.hoverDelay) { state.openFolder(item.id) }
         }
      } else if let dragged = state.draggedItem, dragged.id != item.id, GridDrop.canEdit, !state.isEditMode,
                !GridDrop.usesSlots, state.affectedIds(for: dragged.id).count == 1 {
         GridDrop.afterHovering(on: item.id, for: GridDrop.settings.dropDelay) {
            guard state.draggedItem?.id == dragged.id else { return }
            // Pages may be empty until the drop, so they aren't normalized here
            withAnimation(LaunchpadConstants.dragDropAnimation) {
               GridEditor.reorder(dragged.id, onto: item.id, in: &AppManager.shared.pages)
            }
         }
      }
   }

   func dropExited(info: DropInfo) {
      if GridDrop.state.dropTarget == item.id { GridDrop.state.dropTarget = nil }
   }

   func dropUpdated(info: DropInfo) -> DropProposal? {
      DropProposal(operation: GridDrop.state.draggedItem == nil ? .copy : .move)
   }

   func performDrop(info: DropInfo) -> Bool {
      let state = GridDrop.state
      defer { state.endDrag() }
      guard let dragged = state.draggedItem else {
         guard case .app(let app) = item else { return false }
         GridDrop.open(info, withApp: app.path)
         return true
      }
      guard GridDrop.canEdit else { return false }

      let ids = state.affectedIds(for: dragged.id)
      let settings = GridDrop.settings
      GridDrop.edit { pages in
         // Dropped on itself: only keep the order reached while dragging
         guard !ids.contains(item.id) else { return }
         GridEditor.combine(ids, onto: item.id, newFolderName: L10n.newFolder, capacity: settings.appsPerPage, keepSlots: GridDrop.usesSlots, in: &pages)
      }
      state.selection = []
      return true
   }
}

/// Dropping on the empty part of a page, or on an empty cell of the free layout
struct PageDropDelegate: DropDelegate {
   let page: Int
   var slot: Int?

   func validateDrop(info: DropInfo) -> Bool {
      GridDrop.state.draggedItem != nil && GridDrop.canEdit
   }

   func dropUpdated(info: DropInfo) -> DropProposal? {
      DropProposal(operation: .move)
   }

   func performDrop(info: DropInfo) -> Bool {
      let state = GridDrop.state
      defer { state.endDrag() }
      guard let dragged = state.draggedItem, GridDrop.canEdit else { return false }
      let ids = state.affectedIds(for: dragged.id)
      let settings = GridDrop.settings
      GridDrop.edit { GridEditor.move(ids, toPage: page, slot: GridDrop.usesSlots ? slot : nil, capacity: settings.appsPerPage, in: &$0) }
      state.selection = []
      return true
   }
}

/// Dropping on an app inside of an open folder, or on the folder's background
struct FolderDropDelegate: DropDelegate {
   let folder: Folder
   var target: AppInfo?

   func dropEntered(info: DropInfo) {
      let state = GridDrop.state
      guard let target else { return }
      state.dropTarget = target.id
      guard let dragged = state.draggedFolderApp, dragged.id != target.id, GridDrop.canEdit else { return }
      GridDrop.afterHovering(on: target.id, for: GridDrop.settings.dropDelay) {
         guard state.draggedFolderApp?.id == dragged.id, var current = currentFolder,
               let from = current.apps.firstIndex(where: { $0.id == dragged.id }),
               let to = current.apps.firstIndex(where: { $0.id == target.id }) else { return }
         current.apps.insert(current.apps.remove(at: from), at: to)
         withAnimation(LaunchpadConstants.dragDropAnimation) { AppManager.shared.updateFolder(current) }
      }
   }

   func dropExited(info: DropInfo) {
      if let target, GridDrop.state.dropTarget == target.id { GridDrop.state.dropTarget = nil }
   }

   func dropUpdated(info: DropInfo) -> DropProposal? {
      let isInternal = GridDrop.state.draggedFolderApp != nil || GridDrop.state.draggedItem != nil
      return DropProposal(operation: isInternal ? .move : .copy)
   }

   func performDrop(info: DropInfo) -> Bool {
      let state = GridDrop.state
      defer { state.endDrag() }

      if let dragged = state.draggedFolderApp {
         guard GridDrop.canEdit else { return false }
         if target == nil, var current = currentFolder, let from = current.apps.firstIndex(where: { $0.id == dragged.id }) {
            current.apps.append(current.apps.remove(at: from))
            withAnimation(LaunchpadConstants.dragDropAnimation) { AppManager.shared.updateFolder(current) }
         }
         AppManager.shared.saveAppGridItems()
         return true
      }
      if let dragged = state.draggedItem {
         guard GridDrop.canEdit else { return false }
         let ids = state.affectedIds(for: dragged.id)
         GridDrop.edit {
            GridEditor.combine(ids, onto: folder.id, newFolderName: "", capacity: GridDrop.settings.appsPerPage, keepSlots: GridDrop.usesSlots, in: &$0)
         }
         state.selection = []
         return true
      }
      guard let target else { return false }
      GridDrop.open(info, withApp: target.path)
      return true
   }

   private var currentFolder: Folder? {
      AppManager.shared.pages.joined().first { $0.id == folder.id }?.folder
   }
}

/// Dropping next to an open folder takes the app out of it
struct RemoveFromFolderDropDelegate: DropDelegate {
   let folderId: UUID

   func validateDrop(info: DropInfo) -> Bool {
      GridDrop.canEdit && (GridDrop.state.draggedFolderApp != nil || GridDrop.state.draggedItem != nil)
   }

   func dropUpdated(info: DropInfo) -> DropProposal? {
      DropProposal(operation: .move)
   }

   func performDrop(info: DropInfo) -> Bool {
      let state = GridDrop.state
      defer { state.endDrag() }
      guard let app = state.draggedFolderApp else {
         state.openFolder(nil)
         return false
      }
      GridDrop.edit { GridEditor.removeApp(app.id, fromFolder: folderId, in: &$0) }
      if GridEditor.locate(folderId, in: AppManager.shared.pages) == nil { state.openFolder(nil) }
      return true
   }
}
