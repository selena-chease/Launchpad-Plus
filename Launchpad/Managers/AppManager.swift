import AppKit
import Foundation

@MainActor
final class AppManager: ObservableObject {
   static let shared = AppManager()

   private let userDefaults = UserDefaults.standard
   private let gridItemsKey = "LaunchpadAppGridItems"
   private let hiddenAppsKey = "LaunchpadHiddenApps"
   private let customNamesKey = "LaunchpadCustomNames"
   private let iconManager = IconCacheManager.shared
   private let importManager = DatabaseImportManager.shared
   private let settingsManager = SettingsManager.shared

   /// Everything read from an app bundle, so that reloading the grid doesn't have to read it again
   private struct CachedApp {
      var app: AppInfo
      let originalName: String
      let modified: Date
      let read: Date
   }

   private var appCache: [String: CachedApp] = [:]
   /// All installed apps with the time they were last changed, so that updates are noticed too
   private var knownApps: [String: Date] = [:]
   private var refreshTask: Task<Void, Never>?
   private var folderWatchers: [DispatchSourceFileSystemObject] = []
   private var watchedFolders: [String] = []

   /// The order on screen. Only the default order is the user's own layout and may be saved as such.
   private(set) var sortOrder: SortOrder = .defaultLayout

   /// The layout before the last reorganization, for undo
   private(set) var previousLayout: [[String: Any]]?

   @Published var pages: [[AppGridItem]]
   @Published var hiddenAppPaths: Set<String> {
      didSet {
         saveHiddenApps()
      }
   }
   private(set) var customNames: [String: String] {
      didSet {
         userDefaults.set(customNames, forKey: customNamesKey)
      }
   }

   private init() {
      self.pages = [[]]
      self.hiddenAppPaths = Set(userDefaults.stringArray(forKey: hiddenAppsKey) ?? [])
      self.customNames = userDefaults.dictionary(forKey: customNamesKey) as? [String: String] ?? [:]
   }

   var allApps: [AppInfo] {
      pages.joined().flatMap(\.allApps)
   }

   // MARK: - Loading and saving

   func loadAppGridItems(appsPerPage: Int) {
      let gridItems = loadLayoutFromUserDefaults(for: discoverApps())
      sortOrder = .defaultLayout
      pages = groupItemsByPage(items: gridItems, appsPerPage: appsPerPage)
      if settingsManager.settings.sortOrder != .defaultLayout {
         sortItems(by: settingsManager.settings.sortOrder, appsPerPage: appsPerPage)
      }
   }

   /// Saves the arrangement. Uninstalled apps are passed as `forgotten`, so that no place is kept for them.
   func saveAppGridItems(forgetting forgotten: Set<String> = []) {
      let items = pages.flatMap { $0 }
      guard sortOrder != .defaultLayout, let saved = savedLayout else {
         userDefaults.set(keepingAbsentApps(in: items, forgetting: forgotten), forKey: gridItemsKey)
         return
      }

      // A sorted view is only a view: keep the user's own arrangement and update names and counters in it
      let folders = Dictionary(items.compactMap { $0.folder }.map { ($0.id.uuidString, $0) }) { first, _ in first }
      let counts = Dictionary(allApps.map { ($0.path, $0.openCount) }) { max($0, $1) }
      func updated(_ data: [String: Any]) -> [String: Any] {
         var data = data
         if let path = data["path"] as? String, let count = counts[path] { data["openCount"] = count }
         if let id = data["id"] as? String, let folder = folders[id] { data["name"] = folder.name }
         if let apps = data["apps"] as? [[String: Any]] { data["apps"] = apps.map(updated) }
         return data
      }
      userDefaults.set(saved.map(updated), forKey: gridItemsKey)
   }

   private var savedLayout: [[String: Any]]? {
      userDefaults.array(forKey: gridItemsKey) as? [[String: Any]]
   }

   /// The user's own arrangement, also while a sorted view is shown
   private var currentLayout: [[String: Any]] {
      sortOrder == .defaultLayout ? keepingAbsentApps(in: pages.flatMap { $0 }) : savedLayout ?? []
   }

   /// Adds the saved apps that aren't on screen: hidden ones, and those that are missing for now because they are
   /// being updated or their disk isn't connected. Otherwise they would lose their place, folder and usage count.
   private func keepingAbsentApps(in items: [AppGridItem], forgetting forgotten: Set<String> = []) -> [[String: Any]] {
      let shown = Set(items.flatMap(\.appPaths))
      var known = shown.union(forgotten)
      let now = Date().timeIntervalSinceReferenceDate

      func absent(_ data: [String: Any]) -> [String: Any]? {
         guard let path = data["path"] as? String, !known.contains(path) else { return nil }
         var data = data
         if hiddenAppPaths.contains(path) {
            data["absentSince"] = nil
         } else {
            let since = data["absentSince"] as? Double ?? now
            guard now - since < LaunchpadConstants.absentAppLifetime else { return nil }
            data["absentSince"] = since
         }
         known.insert(path)
         return data
      }

      var layout = Dictionary(grouping: items.map { $0.serialize() }) { $0["page"] as? Int ?? 0 }
      var positions: [Int: Int] = [:]
      for var data in savedLayout ?? [] {
         let page = data["page"] as? Int ?? 0, position = positions[page, default: 0]
         positions[page] = position + 1

         var kept: [[String: Any]] = []
         if let apps = data["apps"] as? [[String: Any]] {
            let missing = apps.enumerated().compactMap { index, app in absent(app).map { (index: index, app: $0) } }
            guard !missing.isEmpty else { continue }
            let id = data["id"] as? String
            let place = layout.lazy.compactMap { page, items in
               items.firstIndex { $0["type"] as? String == "folder" && $0["id"] as? String == id }.map { (page: page, index: $0) }
            }.first
            if let place {
               var members = layout[place.page]![place.index]["apps"] as? [[String: Any]] ?? []
               for (index, app) in missing { members.insert(app, at: min(index, members.count)) }
               layout[place.page]![place.index]["apps"] = members
            } else if apps.contains(where: { shown.contains($0["path"] as? String ?? "") }) {
               // The folder was dissolved in the meantime
               kept = missing.map { $0.app.merging(["page": page]) { $1 } }
            } else {
               data["apps"] = missing.map(\.app)
               kept = [data]
            }
         } else if let app = absent(data) {
            kept = [app]
         }
         layout[page, default: []].insert(contentsOf: kept, at: min(position, layout[page]?.count ?? 0))
      }
      return layout.keys.sorted().flatMap { layout[$0]! }
   }

   func clearAppGridItems(appsPerPage: Int) {
      userDefaults.removeObject(forKey: gridItemsKey)
      loadAppGridItems(appsPerPage: appsPerPage)
   }

   /// Reads all apps again, including icons
   func refreshApps(appsPerPage: Int) {
      appCache.removeAll()
      iconManager.clearCache()
      loadAppGridItems(appsPerPage: appsPerPage)
      saveAppGridItems()
   }

   func recalculatePages(appsPerPage: Int) {
      // A sorted view has no pages of its own, so it is always filled completely
      guard sortOrder == .defaultLayout else { return sortItems(by: sortOrder, appsPerPage: appsPerPage) }
      pages = groupItemsByPage(items: pages.flatMap { $0 }, appsPerPage: appsPerPage)
   }

   /// Applies an edit made with `GridEditor` and saves the result
   func edit(appsPerPage: Int, _ change: (inout [[AppGridItem]]) -> Void) {
      var updated = pages
      change(&updated)
      GridEditor.normalize(&updated, capacity: appsPerPage)
      pages = updated
      saveAppGridItems()
   }

   // MARK: - Import and export

   func importFromOldLaunchpad(appsPerPage: Int) -> Bool {
      guard importManager.oldLaunchpadDatabaseExists() else { return false }

      let apps = discoverApps()
      var gridItems = importManager.readOldLaunchpadLayout(currentApps: apps)
      guard !gridItems.isEmpty else { return false }

      sortOrder = .defaultLayout
      addRemainingApps(items: &gridItems, apps: apps)
      pages = groupItemsByPage(items: gridItems, appsPerPage: appsPerPage)
      saveAppGridItems()
      return true
   }

   /// Writes layout, categories, custom names and hidden apps to one file
   func exportBackup(to url: URL) throws {
      let backup: [String: Any] = [
         "layout": currentLayout,
         "categories": CategoryManager.shared.serializeCategories(),
         "customNames": customNames,
         "hiddenApps": hiddenAppPaths.sorted()
      ]
      try JSONSerialization.data(withJSONObject: backup, options: [.prettyPrinted, .sortedKeys]).write(to: url, options: .atomic)
   }

   /// Reads a file written by `exportBackup`, or a layout or category file of an older version
   func importBackup(from url: URL, appsPerPage: Int) throws {
      let content = try JSONSerialization.jsonObject(with: Data(contentsOf: url))
      var layout: [[String: Any]]?

      if let backup = content as? [String: Any], let items = backup["layout"] as? [[String: Any]] {
         layout = items
         if let categories = backup["categories"] as? [[String: Any]] { CategoryManager.shared.replaceCategories(with: categories) }
         if let names = backup["customNames"] as? [String: String] { customNames = names }
         if let hidden = backup["hiddenApps"] as? [String] { hiddenAppPaths = Set(hidden) }
      } else if let items = content as? [[String: Any]], items.contains(where: { $0["type"] != nil }) {
         layout = items
      } else if let items = content as? [[String: Any]], items.contains(where: { $0["appPaths"] != nil }) {
         CategoryManager.shared.replaceCategories(with: items)
      } else {
         throw CocoaError(.fileReadCorruptFile)
      }

      if let layout {
         userDefaults.set(layout, forKey: gridItemsKey)
      }
      loadAppGridItems(appsPerPage: appsPerPage)
      saveAppGridItems()
   }

   // MARK: - Sorting

   func sortItems(by sortOrder: SortOrder, appsPerPage: Int) {
      if sortOrder == .defaultLayout {
         let gridItems = loadLayoutFromUserDefaults(for: discoverApps())
         self.sortOrder = sortOrder
         pages = groupItemsByPage(items: gridItems, appsPerPage: appsPerPage)
         return
      }

      // Without a saved layout there would be nothing to return to
      if self.sortOrder == .defaultLayout && savedLayout == nil { saveAppGridItems() }
      self.sortOrder = sortOrder

      let items = pages.flatMap { $0 }
      let sorted: [AppGridItem]
      switch sortOrder {
      case .defaultLayout, .name:
         sorted = items.sorted(by: Self.byName)
      case .itemType:
         sorted = items.sorted { $0.isFolder != $1.isFolder ? $0.isFolder : Self.byName($0, $1) }
      case .lastOpened:
         sorted = items.sorted { Self.byDate($0, $1, keyPath: \.lastOpenedDate) }
      case .installDate:
         sorted = items.sorted { Self.byDate($0, $1, keyPath: \.installDate) }
      case .mostOpened:
         sorted = items.sorted(by: Self.byCount)
      }
      pages = groupItemsByPage(items: sorted.map { $0.withUpdatedPage(0).withSlot(nil) }, appsPerPage: appsPerPage)
   }

   /// Opening apps changes these orders, but icons shouldn't move while the launcher is in use
   func updateUsageOrder(appsPerPage: Int) {
      guard sortOrder == .mostOpened || sortOrder == .lastOpened else { return }
      sortItems(by: sortOrder, appsPerPage: appsPerPage)
   }

   /// Permanently rearranges the user's own layout. Folders stay together.
   func reorganize(by rule: ReorganizeRule, appsPerPage: Int) {
      let backup = currentLayout
      if sortOrder != .defaultLayout {
         sortItems(by: .defaultLayout, appsPerPage: appsPerPage)
      }

      var items = pages.flatMap { $0 }
      switch rule {
      case .name:
         items.sort(by: Self.byName)
      case .appleFirst:
         func isApple(_ item: AppGridItem) -> Bool { item.allApps.allSatisfy { $0.bundleId.hasPrefix("com.apple.") } }
         items.sort { isApple($0) != isApple($1) ? isApple($0) : Self.byName($0, $1) }
      case .dateAdded:
         items.sort { Self.byDate($0, $1, keyPath: \.installDate) }
      case .usage:
         items.sort(by: Self.byCount)
      case .color:
         let hues = Dictionary(items.map { ($0.id, $0.allApps.first?.icon.dominantHue ?? 2) }) { first, _ in first }
         items.sort { hues[$0.id]! != hues[$1.id]! ? hues[$0.id]! < hues[$1.id]! : Self.byName($0, $1) }
      case .fillGaps:
         break
      }

      previousLayout = backup
      pages = groupItemsByPage(items: items.map { $0.withUpdatedPage(0).withSlot(nil) }, appsPerPage: appsPerPage)
      saveAppGridItems()
   }

   func undoReorganize(appsPerPage: Int) {
      guard let layout = previousLayout else { return }
      previousLayout = nil
      userDefaults.set(layout, forKey: gridItemsKey)
      loadAppGridItems(appsPerPage: appsPerPage)
   }

   private static func byName(_ item1: AppGridItem, _ item2: AppGridItem) -> Bool {
      item1.name.localizedStandardCompare(item2.name) == .orderedAscending
   }

   private static func byCount(_ item1: AppGridItem, _ item2: AppGridItem) -> Bool {
      item1.openCount != item2.openCount ? item1.openCount > item2.openCount : byName(item1, item2)
   }

   /// Newest first, items without a date last
   private static func byDate(_ item1: AppGridItem, _ item2: AppGridItem, keyPath: KeyPath<AppGridItem, Date?>) -> Bool {
      let date1 = item1[keyPath: keyPath] ?? .distantPast
      let date2 = item2[keyPath: keyPath] ?? .distantPast
      return date1 != date2 ? date1 > date2 : byName(item1, item2)
   }

   // MARK: - Discovery

   private var searchLocations: [String] {
      ["/Applications", "/System/Applications", NSHomeDirectory() + "/Applications"] + settingsManager.settings.customAppLocations
   }

   private func discoverApps() -> [AppInfo] {
      knownApps = Self.installedApps(in: searchLocations)
      return knownApps.map(appInfo).sorted(by: Self.byAppName)
   }

   private static func byAppName(_ app1: AppInfo, _ app2: AppInfo) -> Bool {
      let order = app1.name.localizedStandardCompare(app2.name)
      return order == .orderedSame ? app1.path < app2.path : order == .orderedAscending
   }

   private nonisolated static func installedApps(in directories: [String]) -> [String: Date] {
      Dictionary(findApps(in: directories).map { ($0, modificationDate(ofPath: $0)) }) { first, _ in first }
   }

   /// Follows links, because Safari is one
   private nonisolated static func modificationDate(ofPath path: String) -> Date {
      var info = stat()
      guard stat(path, &info) == 0 else { return .distantPast }
      return Date(timeIntervalSince1970: Double(info.st_mtimespec.tv_sec) + Double(info.st_mtimespec.tv_nsec) / 1e9)
   }

   private nonisolated static func findApps(in directories: [String]) -> [String] {
      directories.flatMap { findApps(in: $0, depth: 0) }
   }

   private nonisolated static func findApps(in directory: String, depth: Int) -> [String] {
      guard depth < 3, let contents = try? FileManager.default.contentsOfDirectory(atPath: directory) else { return [] }
      return contents.flatMap { item -> [String] in
         guard !item.hasPrefix(".") else { return [] }
         let path = "\(directory)/\(item)"
         if item.hasSuffix(".app") { return [path] }
         var isDirectory: ObjCBool = false
         guard FileManager.default.fileExists(atPath: path, isDirectory: &isDirectory), isDirectory.boolValue else { return [] }
         return findApps(in: path, depth: depth + 1)
      }
   }

   private func appInfo(forPath path: String, modified: Date) -> AppInfo {
      if var cached = appCache[path], cached.modified == modified, cached.read.timeIntervalSinceNow > -600 {
         cached.app.name = customNames[path] ?? cached.originalName
         cached.app.icon = iconManager.icon(forPath: path)
         return cached.app
      }

      let previous = appCache[path]
      if previous?.modified != modified { iconManager.removeIcon(forPath: path) }

      let url = URL(fileURLWithPath: path)
      let metadata = NSMetadataItem(url: url)
      let name = appName(metadata: metadata, fallback: url.deletingPathExtension().lastPathComponent)
      let app = AppInfo(
         id: previous?.app.id ?? UUID(),
         name: customNames[path] ?? name,
         icon: iconManager.icon(forPath: path),
         path: path,
         bundleId: bundleId(forPath: path) ?? "unknown.bundle.\(name)",
         lastOpenedDate: metadata?.value(forAttribute: kMDItemLastUsedDate as String) as? Date,
         installDate: metadata?.value(forAttribute: kMDItemDateAdded as String) as? Date
      )
      appCache[path] = CachedApp(app: app, originalName: name, modified: modified, read: Date())
      return app
   }

   /// `Bundle` keeps what it read first, even if that was an app that was still being installed
   private func bundleId(forPath path: String) -> String? {
      let info = NSDictionary(contentsOf: URL(fileURLWithPath: path).appendingPathComponent("Contents/Info.plist"))
      return info?["CFBundleIdentifier"] as? String ?? Bundle(path: path)?.bundleIdentifier
   }

   private func appName(metadata: NSMetadataItem?, fallback: String) -> String {
      guard let displayName = metadata?.value(forAttribute: kMDItemDisplayName as String) as? String else { return fallback }
      let name = displayName.trimmingCharacters(in: .whitespacesAndNewlines)
      return name.lowercased().hasSuffix(".app") ? String(name.dropLast(4)) : name
   }

   /// Looks for installed, updated or removed apps in the background and reloads the grid only if there are any
   func refreshIfNeeded() {
      let locations = searchLocations
      Task {
         let found = await Task.detached(priority: .utility) { Self.installedApps(in: locations) }.value
         guard found != knownApps, LauncherState.shared.draggedItem == nil else { return }
         loadAppGridItems(appsPerPage: settingsManager.settings.appsPerPage)
      }
   }

   /// Keeps the grid up to date while the app is running
   func watchAppFolders() {
      let folders = searchLocations
      guard folders != watchedFolders else { return }
      watchedFolders = folders
      folderWatchers.forEach { $0.cancel() }
      folderWatchers = folders.compactMap { folder in
         let descriptor = open(folder, O_EVTONLY)
         guard descriptor >= 0 else { return nil }
         let source = DispatchSource.makeFileSystemObjectSource(fileDescriptor: descriptor, eventMask: .write, queue: .main)
         source.setEventHandler {
            MainActor.assumeIsolated { AppManager.shared.appFolderChanged() }
         }
         source.setCancelHandler { close(descriptor) }
         source.resume()
         return source
      }
   }

   /// Installing an app reports many changes in a row, and at first the app isn't complete
   private func appFolderChanged() {
      refreshTask?.cancel()
      refreshTask = Task {
         try? await Task.sleep(for: .seconds(1))
         if !Task.isCancelled { refreshIfNeeded() }
      }
   }

   // MARK: - Layout data

   private func loadLayoutFromUserDefaults(for apps: [AppInfo]) -> [AppGridItem] {
      guard let savedLayout else {
         return apps.map { .app($0) }
      }

      let appsByPath = Dictionary(apps.map { ($0.path, $0) }) { first, _ in first }
      var gridItems = parseAppGridItems(from: savedLayout, appsByPath: appsByPath)
      addRemainingApps(items: &gridItems, apps: apps)
      return gridItems
   }

   private func parseAppGridItems(from itemsArray: [[String: Any]], appsByPath: [String: AppInfo]) -> [AppGridItem] {
      var usedPaths = Set<String>()
      var usedFolders = Set<UUID>()

      func parseApp(_ data: [String: Any]) -> AppInfo? {
         guard let path = data["path"] as? String, let app = appsByPath[path], usedPaths.insert(path).inserted else { return nil }
         return app.onPage(max(data["page"] as? Int ?? 0, 0), openCount: data["openCount"] as? Int ?? 0, slot: data["slot"] as? Int)
      }

      return itemsArray.compactMap { data in
         switch data["type"] as? String {
         case "app":
            return parseApp(data).map { .app($0) }
         case "folder":
            let apps = (data["apps"] as? [[String: Any]] ?? []).compactMap(parseApp)
            guard !apps.isEmpty else { return nil }
            var id = (data["id"] as? String).flatMap(UUID.init) ?? UUID()
            if !usedFolders.insert(id).inserted { id = UUID() }
            return .folder(Folder(id: id, name: data["name"] as? String ?? "", page: max(data["page"] as? Int ?? 0, 0), apps: apps, slot: data["slot"] as? Int))
         default:
            return nil
         }
      }
   }

   private func addRemainingApps(items: inout [AppGridItem], apps: [AppInfo]) {
      let usedApps = Set(items.flatMap { $0.allApps.map(\.path) })
      let lastPage = items.map(\.page).max() ?? 0
      items += apps.filter { !usedApps.contains($0.path) }.map { .app($0.onPage(lastPage)) }
   }

   /// Page numbers of the result always match the position of the page
   private func groupItemsByPage(items: [AppGridItem], appsPerPage: Int) -> [[AppGridItem]] {
      let visible = items.compactMap(withoutHiddenApps).uniqueOrDefault(by: \.path)
      let groups = Dictionary(grouping: visible, by: \.page)
      var pages = groups.keys.sorted().flatMap { key -> [[AppGridItem]] in
         let group = groups[key]!
         let size = max(appsPerPage, 1)
         return stride(from: 0, to: group.count, by: size).map { Array(group[$0..<min($0 + size, group.count)]) }
      }
      GridEditor.normalize(&pages, capacity: appsPerPage)
      return pages
   }

   // MARK: - Hidden apps

   private func saveHiddenApps() {
      userDefaults.set(Array(hiddenAppPaths), forKey: hiddenAppsKey)
   }

   func hideApp(path: String) {
      hideApps(paths: [path])
   }

   func hideApps(paths: Set<String>) {
      hiddenAppPaths.formUnion(paths)
      loadAppGridItems(appsPerPage: settingsManager.settings.appsPerPage)
   }

   func unhideApp(path: String, appsPerPage: Int) {
      unhideApps(paths: [path], appsPerPage: appsPerPage)
   }

   func unhideApps(paths: Set<String>, appsPerPage: Int) {
      hiddenAppPaths.subtract(paths)
      loadAppGridItems(appsPerPage: appsPerPage)
   }

   func getHiddenApps() -> [AppInfo] {
      // Asked for while typing, so this doesn't search the disk again
      hiddenAppPaths.compactMap { path in knownApps[path].map { appInfo(forPath: path, modified: $0) } }.sorted(by: Self.byAppName)
   }

   private func withoutHiddenApps(_ item: AppGridItem) -> AppGridItem? {
      switch item {
      case .app(let app):
         return hiddenAppPaths.contains(app.path) ? nil : item
      case .folder(var folder):
         folder.apps.removeAll { hiddenAppPaths.contains($0.path) }
         return folder.apps.isEmpty ? nil : .folder(folder)
      case .category:
         return item
      }
   }

   // MARK: - App changes

   /// An empty name restores the original one
   func renameApp(path: String, to name: String) {
      let name = name.trimmingCharacters(in: .whitespacesAndNewlines)
      customNames[path] = name.isEmpty || name == appCache[path]?.originalName ? nil : name
      loadAppGridItems(appsPerPage: settingsManager.settings.appsPerPage)
   }

   func updateFolder(_ folder: Folder) {
      guard let place = GridEditor.locate(folder.id, in: pages) else { return }
      pages[place.page][place.index] = .folder(folder)
   }

   func incrementOpenCount(forPath path: String) {
      incrementOpenCounts(forPaths: [path])
   }

   func incrementOpenCounts(forPaths paths: Set<String>) {
      func opened(_ app: AppInfo) -> AppInfo {
         guard paths.contains(app.path) else { return app }
         var app = app
         app.openCount += 1
         app.lastOpenedDate = Date()
         appCache[app.path]?.app.lastOpenedDate = app.lastOpenedDate
         return app
      }

      var changed = false
      var updated = pages
      for page in updated.indices {
         for index in updated[page].indices where !updated[page][index].appPaths.isDisjoint(with: paths) {
            changed = true
            switch updated[page][index] {
            case .app(let app):
               updated[page][index] = .app(opened(app))
            case .folder(var folder):
               folder.apps = folder.apps.map(opened)
               updated[page][index] = .folder(folder)
            case .category:
               break
            }
         }
      }
      guard changed else { return }
      pages = updated
      saveAppGridItems()
   }
}
