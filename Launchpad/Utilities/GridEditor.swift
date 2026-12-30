import Foundation

/// Every change to the arrangement of pages goes through these functions. Items are looked up by id,
/// never by a remembered page or index, so a stale drag can't corrupt the layout.
enum GridEditor {
   typealias Pages = [[AppGridItem]]

   static func locate(_ id: UUID, in pages: Pages) -> (page: Int, index: Int)? {
      for (page, items) in pages.enumerated() {
         if let index = items.firstIndex(where: { $0.id == id }) { return (page, index) }
      }
      return nil
   }

   /// Moves an item to the place of another one, on any page
   static func reorder(_ id: UUID, onto target: UUID, in pages: inout Pages) {
      guard id != target, let from = locate(id, in: pages), let to = locate(target, in: pages) else { return }
      let item = pages[from.page].remove(at: from.index)
      pages[to.page].insert(item.withUpdatedPage(to.page), at: min(to.index, pages[to.page].count))
      clearSlots(in: &pages, page: from.page)
      clearSlots(in: &pages, page: to.page)
   }

   /// Moves items to the end of a page, or in the free layout to a given slot
   static func move(_ ids: Set<UUID>, toPage page: Int, slot: Int? = nil, capacity: Int, in pages: inout Pages) {
      guard page >= 0 else { return }
      while pages.count <= page { pages.append([]) }

      if slot != nil { // keep everything else where it is
         for index in pages.indices { freeze(&pages[index], capacity: capacity) }
      }
      let moved = extract(ids, from: &pages)
      guard let slot else {
         // On a full page the last items make room, so the moved ones don't end up on the next page
         let index = min(pages[page].count, max(capacity - moved.count, 0))
         pages[page].insert(contentsOf: moved.map { $0.withUpdatedPage(page).withSlot(nil) }, at: index)
         return
      }
      var taken = Set(pages[page].compactMap(\.slot))
      var next = slot
      for item in moved {
         while taken.contains(next) { next += 1 }
         taken.insert(next)
         pages[page].append(item.withUpdatedPage(page).withSlot(next < capacity ? next : nil))
      }
   }

   /// Combines apps with the target: into the target folder, or into a new folder in place of the target app.
   /// Folders among the ids are left alone. Returns the folder's id.
   @discardableResult
   static func combine(_ ids: Set<UUID>, onto target: UUID, newFolderName: String, capacity: Int, keepSlots: Bool, in pages: inout Pages) -> UUID? {
      guard let place = locate(target, in: pages) else { return nil }
      if keepSlots {
         for index in pages.indices { freeze(&pages[index], capacity: capacity) }
      }
      let targetItem = pages[place.page][place.index]
      let appIds = Set(pages.joined().compactMap { $0.appInfo?.id }).intersection(ids).subtracting([target])
      guard !appIds.isEmpty else { return nil }

      let folder: Folder
      let added = extract(appIds, from: &pages).flatMap(\.allApps)
      switch targetItem {
      case .folder(var existing):
         existing.apps.append(contentsOf: added.map { $0.onPage(existing.page) })
         folder = existing
      case .app(let app):
         folder = Folder(name: newFolderName, page: place.page, apps: (added + [app]).map { $0.onPage(place.page) }, slot: app.slot)
      case .category:
         return nil
      }
      guard let index = locate(target, in: pages) else { return nil }
      pages[index.page][index.index] = .folder(folder)
      return folder.id
   }

   /// Takes an app out of a folder and puts it at the end of the folder's page
   static func removeApp(_ appId: UUID, fromFolder folderId: UUID, in pages: inout Pages) {
      guard let place = locate(folderId, in: pages), case .folder(var folder) = pages[place.page][place.index],
            let index = folder.apps.firstIndex(where: { $0.id == appId }) else { return }
      let app = folder.apps.remove(at: index)
      pages[place.page][place.index] = .folder(folder)
      pages[place.page].append(.app(app.onPage(place.page)))
   }

   static func dissolveFolder(_ folderId: UUID, in pages: inout Pages) {
      guard let place = locate(folderId, in: pages), case .folder(let folder) = pages[place.page][place.index] else { return }
      pages[place.page].replaceSubrange(place.index...place.index, with: folder.apps.map { .app($0.onPage(place.page)) })
   }

   static func tidy(page: Int, in pages: inout Pages, capacity: Int) {
      guard pages.indices.contains(page) else { return }
      pages[page] = arrange(pages[page], capacity: capacity).compactMap { $0?.withSlot(nil) }
   }

   /// Removes empty folders and pages, moves overflowing items on, and makes page numbers match reality
   static func normalize(_ pages: inout Pages, capacity: Int) {
      let capacity = max(capacity, 1)
      for index in pages.indices {
         pages[index].removeAll { $0.folder?.apps.isEmpty == true }
      }
      var index = 0
      while index < pages.count {
         if pages[index].count > capacity {
            let overflow = pages[index][capacity...].map { $0.withSlot(nil) }
            pages[index].removeSubrange(capacity...)
            if index + 1 == pages.count { pages.append([]) }
            pages[index + 1].insert(contentsOf: overflow, at: 0)
         }
         index += 1
      }
      pages.removeAll(where: \.isEmpty)
      if pages.isEmpty { pages = [[]] }
      for page in pages.indices {
         pages[page] = pages[page].map { $0.page == page ? $0 : $0.withUpdatedPage(page) }
      }
   }

   /// Cells of a page in the free layout: items with a slot stay there, the others fill the gaps
   static func arrange(_ items: [AppGridItem], capacity: Int) -> [AppGridItem?] {
      var cells = [AppGridItem?](repeating: nil, count: max(capacity, items.count))
      var floating: [AppGridItem] = []
      for item in items {
         if let slot = item.slot, slot >= 0, slot < capacity, cells[slot] == nil {
            cells[slot] = item
         } else {
            floating.append(item)
         }
      }
      var next = 0
      for item in floating {
         while cells[next] != nil { next += 1 }
         cells[next] = item
      }
      return cells
   }

   private static func freeze(_ items: inout [AppGridItem], capacity: Int) {
      items = arrange(items, capacity: capacity).enumerated().compactMap { slot, item in item?.withSlot(slot) }
   }

   private static func clearSlots(in pages: inout Pages, page: Int) {
      pages[page] = pages[page].map { $0.slot == nil ? $0 : $0.withSlot(nil) }
   }

   private static func extract(_ ids: Set<UUID>, from pages: inout Pages) -> [AppGridItem] {
      let extracted = pages.joined().filter { ids.contains($0.id) }
      for index in pages.indices { pages[index].removeAll { ids.contains($0.id) } }
      return extracted
   }
}
