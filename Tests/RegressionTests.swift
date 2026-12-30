import XCTest
import SwiftUI
@testable import LaunchpadPlus

/// One test per bug that was found and fixed, see CHANGELOG.md
@MainActor
final class RegressionTests: BaseTestCase {
   private var folder: URL!

   override func setUp() async throws {
      try await super.setUp()
      SettingsManager.shared.settings = LaunchpadSettings()
      folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
      try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
   }

   override func tearDown() async throws {
      SettingsManager.shared.settings = LaunchpadSettings()
      try? FileManager.default.removeItem(at: folder)
      try await super.tearDown()
   }

   private var paths: [String] { appManager.pages.joined().map(\.path) }

   // MARK: - Layout

   func testUnhiddenAppReturnsToItsPlace() {
      appManager.loadAppGridItems(appsPerPage: 20)
      appManager.edit(appsPerPage: 20) { $0[0].reverse() }
      let layout = paths, hidden = layout[2]
      appManager.incrementOpenCount(forPath: hidden)

      appManager.hideApp(path: hidden)
      appManager.incrementOpenCount(forPath: layout[0]) // saves the layout
      appManager.unhideApp(path: hidden, appsPerPage: 20)

      XCTAssertEqual(paths, layout)
      XCTAssertEqual(appManager.pages[0][2].openCount, 1)
   }

   func testUnhiddenAppReturnsToItsFolder() throws {
      appManager.loadAppGridItems(appsPerPage: 20)
      let items = appManager.pages[0]
      appManager.edit(appsPerPage: 20) {
         GridEditor.combine([items[0].id, items[1].id], onto: items[2].id, newFolderName: "F", capacity: 20, keepSlots: false, in: &$0)
      }
      let apps = try XCTUnwrap(appManager.pages.joined().compactMap(\.folder).first).apps.map(\.path)

      // First one app, then all of them, so that the folder itself disappears
      for hidden in [Set([apps[1]]), Set(apps)] {
         appManager.hideApps(paths: hidden)
         appManager.incrementOpenCount(forPath: items[5].path)
         appManager.unhideApps(paths: hidden, appsPerPage: 20)
         let restored = try XCTUnwrap(appManager.pages.joined().compactMap(\.folder).first)
         XCTAssertEqual(restored.name, "F")
         XCTAssertEqual(restored.apps.map(\.path), apps)
      }
   }

   func testAppKeepsItsPlaceWhileItIsUpdated() throws {
      let app = folder.appendingPathComponent("Aaa Test.app"), away = folder.appendingPathComponent("away")
      try FileManager.default.createDirectory(at: app, withIntermediateDirectories: true)
      SettingsManager.shared.settings.customAppLocations = [folder.path]
      appManager.loadAppGridItems(appsPerPage: 20)
      appManager.saveAppGridItems()
      let layout = paths
      XCTAssertTrue(layout.contains(app.path))

      try FileManager.default.moveItem(at: app, to: away)
      appManager.loadAppGridItems(appsPerPage: 20)
      appManager.incrementOpenCount(forPath: layout[4])
      XCTAssertFalse(paths.contains(app.path))
      try FileManager.default.moveItem(at: away, to: app)
      appManager.loadAppGridItems(appsPerPage: 20)
      XCTAssertEqual(paths, layout)
   }

   func testMovingToAFullPageStaysOnThatPage() {
      var pages = [createMockApps(count: 5), createMockApps(count: 3, startingPage: 1)]
      let moved = pages[1][2]
      GridEditor.move([moved.id], toPage: 0, capacity: 5, in: &pages)
      GridEditor.normalize(&pages, capacity: 5)
      XCTAssertEqual(GridEditor.locate(moved.id, in: pages)?.page, 0)
      XCTAssertEqual(pages.map(\.count), [5, 3])
   }

   func testSortedPagesAreFilledAfterResizingTheGrid() {
      appManager.loadAppGridItems(appsPerPage: 6)
      appManager.sortItems(by: .name, appsPerPage: 6)
      appManager.recalculatePages(appsPerPage: 10)
      XCTAssertTrue(appManager.pages.dropLast().allSatisfy { $0.count == 10 }, "\(appManager.pages.map(\.count))")
      appManager.sortItems(by: .defaultLayout, appsPerPage: 6)
   }

   // MARK: - Settings

   func testUnreadableSettingDoesNotDiscardTheOthers() throws {
      let settings = try LaunchpadSettings.decode(from: Data(#"{"columns":9,"productKey":"Plus+","layoutMode":"cube"}"#.utf8))
      XCTAssertEqual(settings.columns, 9)
      XCTAssertTrue(settings.isActivated)
      XCTAssertEqual(settings.layoutMode, .paged)
   }

   func testGrayAndWideGamutColorsCanBeSaved() {
      XCTAssertEqual(Color(nsColor: NSColor(genericGamma22White: 1, alpha: 1)).toHex(), "FFFFFF")
      XCTAssertEqual(Color(nsColor: NSColor(displayP3Red: 1, green: 1, blue: 1, alpha: 1)).toHex(), "FFFFFF")
      for hex in ["336699", "010203", "FE7F80"] { XCTAssertEqual(Color(hex: hex).toHex(), hex) }
   }

   func testResettingSettingsUpdatesTheGrid() {
      SettingsManager.shared.settings.columns = 2
      SettingsManager.shared.settings.rows = 2
      appManager.loadAppGridItems(appsPerPage: 4)
      let count = appManager.pages.joined().count, order = paths

      let old = SettingsManager.shared.settings
      let reset = SettingsView.save(SettingsManager.shared.resetToDefaults(), replacing: old)
      XCTAssertEqual(reset.appsPerPage, 35)
      XCTAssertEqual(paths, order)

      var small = reset
      small.columns = 3
      small.rows = 3
      _ = SettingsView.save(small, replacing: reset)
      XCTAssertEqual(appManager.pages.joined().count, count)
      XCTAssertLessThanOrEqual(appManager.pages.map(\.count).max() ?? 0, 9)

      let before = SettingsManager.shared.settings
      _ = SettingsView.save(SettingsManager.shared.resetToDefaults(), replacing: before)
      XCTAssertEqual(UserDefaults.standard.array(forKey: gridItemsKey)?.count, count, "the new pages are saved")
   }

   // MARK: - Apps

   func testUninstalledAppIsForgotten() throws {
      let app = folder.appendingPathComponent("Aaa Test.app")
      try FileManager.default.createDirectory(at: app, withIntermediateDirectories: true)
      SettingsManager.shared.settings.customAppLocations = [folder.path]
      appManager.loadAppGridItems(appsPerPage: 20)
      appManager.saveAppGridItems()
      try FileManager.default.removeItem(at: app)
      appManager.loadAppGridItems(appsPerPage: 20)

      func savedPaths() -> [String] {
         (UserDefaults.standard.array(forKey: gridItemsKey) as? [[String: Any]] ?? []).compactMap { $0["path"] as? String }
      }
      appManager.saveAppGridItems()
      appManager.saveAppGridItems()
      XCTAssertEqual(savedPaths().filter { $0 == app.path }.count, 1, "kept once, in case it comes back")
      appManager.saveAppGridItems(forgetting: [app.path])
      XCTAssertFalse(savedPaths().contains(app.path))
   }

   func testHiddenAppOfADissolvedFolderReturnsOnItsOwn() {
      appManager.loadAppGridItems(appsPerPage: 20)
      let items = appManager.pages[0]
      var folderId: UUID?
      appManager.edit(appsPerPage: 20) {
         folderId = GridEditor.combine([items[0].id], onto: items[1].id, newFolderName: "F", capacity: 20, keepSlots: false, in: &$0)
      }
      appManager.hideApp(path: items[0].path)
      appManager.edit(appsPerPage: 20) { GridEditor.dissolveFolder(folderId!, in: &$0) }
      appManager.unhideApp(path: items[0].path, appsPerPage: 20)
      XCTAssertTrue(appManager.pages.joined().compactMap(\.folder).isEmpty)
      XCTAssertEqual(paths.filter { $0 == items[0].path }.count, 1)
   }

   func testUpdatedAppIsNoticed() async throws {
      let app = folder.appendingPathComponent("Aaa Test.app")
      let info = app.appendingPathComponent("Contents/Info.plist")
      try FileManager.default.createDirectory(at: info.deletingLastPathComponent(), withIntermediateDirectories: true)
      SettingsManager.shared.settings.customAppLocations = [folder.path]
      appManager.loadAppGridItems(appsPerPage: 20)

      try PropertyListSerialization.data(fromPropertyList: ["CFBundleIdentifier": "test.updated"], format: .xml, options: 0).write(to: info)
      try FileManager.default.setAttributes([.modificationDate: Date(timeIntervalSinceNow: 60)], ofItemAtPath: app.path)
      appManager.refreshIfNeeded()
      for _ in 0..<40 where appManager.allApps.first(where: { $0.path == app.path })?.bundleId != "test.updated" { await waitForAsync(50_000_000) }
      XCTAssertEqual(appManager.allApps.first { $0.path == app.path }?.bundleId, "test.updated")
   }

   func testMostOpenedOrderIsUpdated() {
      appManager.loadAppGridItems(appsPerPage: 20)
      appManager.sortItems(by: .mostOpened, appsPerPage: 20)
      let last = paths.last!
      appManager.incrementOpenCount(forPath: last)
      appManager.updateUsageOrder(appsPerPage: 20)
      XCTAssertEqual(paths.first, last)
      appManager.sortItems(by: .defaultLayout, appsPerPage: 20)
   }

   func testLinkToASystemAppCannotBeUninstalled() throws {
      let link = folder.appendingPathComponent("Calculator.app")
      try FileManager.default.createSymbolicLink(at: link, withDestinationURL: URL(fileURLWithPath: "/System/Applications/Calculator.app"))
      XCTAssertFalse(Uninstaller.canUninstall(createMockApp(name: "Calculator", path: link.path, page: 0)))
   }

   // MARK: - Drawing

   func testSelectionAndEditModeAreDrawn() async throws {
      let state = LauncherState.shared
      state.reset()
      state.clearTransientState()
      appManager.pages = [createMockApps(count: 4)]
      let view = NSHostingView(rootView: PagedGridView(pages: appManager.pages, settings: LaunchpadSettings(columns: 2, rows: 2), state: state))
      let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 600, height: 500), styleMask: .borderless, backing: .buffered, defer: false)
      window.isReleasedWhenClosed = false
      window.contentView = view

      func draw() async throws -> Data {
         await waitForAsync(300_000_000)
         let bitmap = try XCTUnwrap(view.bitmapImageRepForCachingDisplay(in: view.bounds))
         view.cacheDisplay(in: view.bounds, to: bitmap)
         return try XCTUnwrap(bitmap.tiffRepresentation)
      }
      _ = try await draw()
      let plain = try await draw()
      let unchanged = try await draw()
      XCTAssertEqual(plain, unchanged, "the comparison is reliable")
      state.selection = [appManager.pages[0][0].id]
      let selected = try await draw()
      XCTAssertNotEqual(plain, selected)
      state.clearTransientState()
      let cleared = try await draw()
      XCTAssertEqual(plain, cleared)
   }

   func testArrowKeysReachGridFolderAndSearch() async throws {
      let state = LauncherState.shared, controller = LauncherWindowController.shared
      controller.setup()
      let window = try XCTUnwrap(controller.window)
      state.reset()
      state.clearTransientState()
      let tools = createMockFolder(name: "Tools", page: 0, appCount: 8)
      appManager.pages = [[.folder(tools)] + createMockApps(count: 3)]
      window.contentView?.layoutSubtreeIfNeeded()
      window.orderBack(nil)
      defer { window.orderOut(nil); state.reset(); state.clearTransientState() }
      await waitForAsync(300_000_000)

      func press(_ key: UInt16) async throws {
         let event = try XCTUnwrap(NSEvent.keyEvent(
            with: .keyDown, location: .zero, modifierFlags: [], timestamp: 0, windowNumber: window.windowNumber, context: nil,
            characters: "", charactersIgnoringModifiers: "", isARepeat: false, keyCode: key
         ))
         NSApplication.shared.sendEvent(event)
         await waitForAsync(50_000_000)
      }
      try await press(KeyCodeConstants.downArrow)
      XCTAssertEqual(state.selection, [tools.id])
      try await press(KeyCodeConstants.rightArrow)
      XCTAssertEqual(state.selection, [appManager.pages[0][1].id])

      state.openFolder(tools.id)
      await waitForAsync()
      try await press(KeyCodeConstants.downArrow)
      XCTAssertEqual(state.folderIndex, 0)
      try await press(KeyCodeConstants.rightArrow)
      XCTAssertEqual(state.folderIndex, 1)

      // A folder that no longer exists must not leave the dimmed grid behind
      let items = appManager.pages
      appManager.pages = [Array(items[0].dropFirst())]
      await waitForAsync()
      XCTAssertNil(state.openFolderId)
      XCTAssertFalse(state.hasOverlay)
      appManager.pages = items

      state.searchText = "test"
      await waitForAsync()
      XCTAssertEqual(state.searchResults.count, 3)
      try await press(KeyCodeConstants.rightArrow)
      XCTAssertEqual(state.searchIndex, 1)
   }

   // MARK: - Keyboard

   func testArrowKeysSkipEmptyCells() {
      // X X .
      // . . X
      // X
      let cells = [true, true, false, false, false, true, true]
      func next(_ index: Int, _ direction: NavigationHelper.Direction) -> Int? {
         NavigationHelper.nextCell(from: index, direction, occupied: cells, columns: 3)
      }
      XCTAssertEqual(next(1, .right), 5)
      XCTAssertEqual(next(5, .left), 1)
      XCTAssertEqual(next(0, .down), 6)
      XCTAssertEqual(next(6, .up), 0)
      XCTAssertEqual(next(1, .down), 6, "the last row is shorter")
      XCTAssertNil(next(0, .left))
      XCTAssertNil(next(0, .up))
      XCTAssertNil(next(6, .right))
      XCTAssertNil(next(6, .down))
      XCTAssertNil(NavigationHelper.nextCell(from: 9, .left, occupied: cells, columns: 3))
   }
}
