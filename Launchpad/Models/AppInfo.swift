import AppKit

struct AppInfo: Identifiable, Equatable, Hashable {
   let id: UUID
   var name: String
   var icon: NSImage
   let path: String
   let bundleId: String
   var lastOpenedDate: Date?
   let installDate: Date?
   var page: Int
   var openCount: Int
   /// Fixed grid position, only used by the free layout
   var slot: Int?

   init(id: UUID = UUID(), name: String, icon: NSImage, path: String, bundleId: String, lastOpenedDate: Date?, installDate: Date?, page: Int = 0, openCount: Int = 0, slot: Int? = nil) {
      self.id = id
      self.name = name
      self.icon = icon
      self.path = path
      self.bundleId = bundleId
      self.lastOpenedDate = lastOpenedDate
      self.installDate = installDate
      self.page = page
      self.openCount = openCount
      self.slot = slot
   }
}

extension AppInfo {
   func onPage(_ page: Int, openCount: Int? = nil, slot: Int? = nil) -> AppInfo {
      var app = self
      app.page = page
      app.slot = slot
      if let openCount { app.openCount = openCount }
      return app
   }
}
