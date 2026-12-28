import XCTest
@testable import LaunchpadPlus

@MainActor
final class GridEditorTests: BaseTestCase {
   private func apps(_ count: Int, page: Int = 0) -> [AppGridItem] { createMockApps(count: count, startingPage: page) }

   func testReorderAcrossPagesKeepsEveryItem() {
      var pages = [apps(3), apps(2, page: 1)]
      let moved = pages[0][0], target = pages[1][1]
      GridEditor.reorder(moved.id, onto: target.id, in: &pages)
      XCTAssertEqual(pages.map(\.count), [2, 3])
      XCTAssertEqual(pages[1][1].id, moved.id)
      XCTAssertEqual(pages[1][1].page, 1)
   }

   func testCombineAppsCreatesFolderInPlace() {
      var pages = [apps(4)]
      let ids = Set([pages[0][0].id, pages[0][3].id])
      GridEditor.combine(ids, onto: pages[0][2].id, newFolderName: "New", capacity: 10, keepSlots: false, in: &pages)
      XCTAssertEqual(pages[0].count, 2)
      XCTAssertEqual(pages[0][1].folder?.apps.count, 3)
   }

   func testCombineLeavesFoldersAlone() {
      let folder = createMockFolder(name: "A", page: 0)
      var pages = [apps(1) + [.folder(folder)]]
      GridEditor.combine([folder.id], onto: pages[0][0].id, newFolderName: "New", capacity: 10, keepSlots: false, in: &pages)
      XCTAssertEqual(pages[0].count, 2)
   }

   func testRemovingLastAppRemovesFolder() {
      let folder = createMockFolder(name: "A", page: 0, appCount: 1)
      var pages: [[AppGridItem]] = [[.folder(folder)]]
      GridEditor.removeApp(folder.apps[0].id, fromFolder: folder.id, in: &pages)
      GridEditor.normalize(&pages, capacity: 10)
      XCTAssertEqual(pages[0].map(\.isFolder), [false])
   }

   func testNormalizeMovesOverflowAndRenumbers() {
      var pages = [[], apps(7, page: 5), apps(3, page: 9)]
      let order = pages.joined().map(\.id)
      GridEditor.normalize(&pages, capacity: 5)
      XCTAssertEqual(pages.map(\.count), [5, 5])
      XCTAssertEqual(pages.joined().map(\.id), order)
      XCTAssertEqual(pages.map { Set($0.map(\.page)) }, [[0], [1]])
   }

   func testFreeLayoutKeepsGaps() {
      var pages = [apps(3)]
      let ids = pages[0].map(\.id)
      GridEditor.move([ids[0]], toPage: 0, slot: 8, capacity: 10, in: &pages)
      GridEditor.normalize(&pages, capacity: 10)
      let cells = GridEditor.arrange(pages[0], capacity: 10).map { $0?.id }
      XCTAssertEqual(cells, [nil, ids[1], ids[2], nil, nil, nil, nil, nil, ids[0], nil])

      GridEditor.tidy(page: 0, in: &pages, capacity: 10)
      XCTAssertEqual(GridEditor.arrange(pages[0], capacity: 10).prefix(4).map { $0?.id }, [ids[1], ids[2], ids[0], nil])
   }

   func testArrangeHandlesInvalidAndDuplicateSlots() {
      let items = [apps(1)[0].withSlot(1), apps(1)[0].withSlot(1), apps(1)[0].withSlot(99), apps(1)[0].withSlot(-3)]
      let cells = GridEditor.arrange(items, capacity: 4)
      XCTAssertEqual(Set(cells.compactMap { $0?.id }), Set(items.map(\.id)))
   }

   func testLayoutNeverOverflowsItsCells() {
      for size in [CGSize(width: 1512, height: 700), CGSize(width: 560, height: 300), .zero] {
         for (columns, rows) in [(7, 5), (20, 15), (2, 2)] {
            let layout = LayoutMetrics(size: size, columns: columns, rows: rows, iconSize: 200, margin: 300)
            XCTAssertGreaterThan(layout.cellWidth, 0)
            XCTAssertGreaterThan(layout.cellHeight, 0)
            if size != .zero && columns < 20 {
               XCTAssertLessThanOrEqual(layout.iconSize, layout.cellWidth)
               XCTAssertLessThanOrEqual(layout.iconSize + layout.fontSize * 1.3 + LayoutMetrics.labelSpacing, layout.cellHeight + 1)
            }
         }
      }
   }
}
