import SwiftUI

extension AppGridItem {
   var path: String {
      switch self {
      case .app(let app): return app.path
      case .folder: return ""
      case .category: return ""
      }
   }

   var lastOpenedDate: Date? {
      switch self {
      case .app(let app): return app.lastOpenedDate
      case .folder(let folder): return folder.apps.compactMap(\.lastOpenedDate).max()
      case .category: return nil
      }
   }

   var installDate: Date? {
      switch self {
      case .app(let app): return app.installDate
      case .folder(let folder): return folder.apps.compactMap(\.installDate).max()
      case .category: return nil
      }
   }

   var openCount: Int {
      switch self {
      case .app(let app): return app.openCount
      case .folder(let folder): return folder.apps.map(\.openCount).reduce(0, +)
      case .category: return 0
      }
   }

   var appPaths: Set<String> {
      switch self {
      case .app(let app): return [app.path]
      case .folder(let folder): return Set(folder.apps.map(\.path))
      case .category: return []
      }
   }

   func serialize() -> [String: Any] {
      switch self {
      case .app(let app): return serialize(app)
      case .folder(let folder): return serialize(folder)
      case .category: return [:]
      }
   }

   func serialize(_ folder: Folder) -> [String : Any] {
      var data: [String: Any] = [
         "type": "folder",
         "id": folder.id.uuidString,
         "name": folder.name,
         "page": folder.page,
         "apps": folder.apps.map(serialize)
      ]
      data["slot"] = folder.slot
      return data
   }

   func serialize(_ app: AppInfo) -> [String: Any] {
      var data: [String: Any] = [
         "type": "app",
         "id": app.id.uuidString,
         "name": app.name,
         "page": app.page,
         "path": app.path,
         "openCount": app.openCount
      ]
      data["slot"] = app.slot
      return data
   }

   func withUpdatedPage(_ newPage: Int) -> AppGridItem {
      switch self {
      case .app(var app):
         app.page = newPage
         return .app(app)
      case .folder(var folder):
         folder.page = newPage
         return .folder(folder)
      case .category:
         return self
      }
   }

   func withSlot(_ slot: Int?) -> AppGridItem {
      switch self {
      case .app(var app):
         app.slot = slot
         return .app(app)
      case .folder(var folder):
         folder.slot = slot
         return .folder(folder)
      case .category:
         return self
      }
   }

   var allApps: [AppInfo] {
      switch self {
      case .app(let app): return [app]
      case .folder(let folder): return folder.apps
      case .category: return []
      }
   }
}
