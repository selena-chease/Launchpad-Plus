import Foundation

struct Folder: Identifiable, Equatable {
   let id: UUID
   var name: String
   var page: Int
   var apps: [AppInfo]
   /// Fixed grid position, only used by the free layout
   var slot: Int?

   init(id: UUID = UUID(), name: String, page: Int, apps: [AppInfo], slot: Int? = nil) {
      self.id = id
      self.name = name
      self.apps = apps
      self.page = page
      self.slot = slot
   }

   var previewApps: [AppInfo] {
      Array(apps.prefix(LaunchpadConstants.folderPreviewCount))
   }
}
