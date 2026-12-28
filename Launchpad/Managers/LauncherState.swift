import AppKit
import SwiftUI

/// What is currently going on in the launcher window
@MainActor
final class LauncherState: ObservableObject {
   static let shared = LauncherState()

   enum ScrollTarget { case top, bottom }

   /// Page 0 shows the categories, the grid starts at page 1
   @Published var currentPage = 1
   @Published var searchText = ""
   @Published var showSettings = false
   @Published var selection: Set<UUID> = []
   @Published var draggedItem: AppGridItem?
   @Published var draggedFolderApp: AppInfo?
   @Published var dropTarget: UUID?
   @Published var openFolderId: UUID?
   @Published var selectedCategory: Category?
   @Published var isEditMode = false
   @Published var renamedItem: AppGridItem?
   @Published var uninstallPlan: UninstallPlan?
   @Published var errorMessage: String?
   @Published var scrollTarget: ScrollTarget?

   /// Space taken by the menu bar, the notch and the Dock
   @Published var insets = EdgeInsets()
   @Published var displayName = ""
   /// Increases every time the launcher opens
   @Published var openings = 0

   /// Not published: only event handlers need these
   var hoveredItem: UUID?
   var isEditingName = false
   /// The mouse button turned a page, so releasing it isn't a click
   var didSwipe = false
   var isRecordingHotKey = false

   var hasOverlay: Bool {
      openFolderId != nil || selectedCategory != nil || showSettings
   }

   func endDrag() {
      if draggedItem != nil { draggedItem = nil }
      if draggedFolderApp != nil { draggedFolderApp = nil }
      if dropTarget != nil { dropTarget = nil }
   }

   func openFolder(_ id: UUID?) {
      withAnimation(LaunchpadConstants.springAnimation) { openFolderId = id }
      if id == nil {
         isEditingName = false
         draggedFolderApp = nil
      }
   }

   func toggleSelection(_ id: UUID) {
      if selection.remove(id) == nil { selection.insert(id) }
   }

   /// The items a drag or menu command applies to: the whole selection if the item is part of it
   func affectedIds(for id: UUID) -> Set<UUID> {
      selection.contains(id) ? selection : [id]
   }

   func reset() {
      currentPage = 1
      searchText = ""
      openFolderId = nil
      selectedCategory = nil
   }

   /// Clears everything that must not survive hiding the window
   func clearTransientState() {
      endDrag()
      selection = []
      isEditMode = false
      isEditingName = false
      hoveredItem = nil
   }
}

/// Follows the finger while swiping. Separate from `LauncherState` so that only the offset is updated, not the pages.
@MainActor
final class PagerOffset: ObservableObject {
   @Published var value: CGFloat = 0
}
