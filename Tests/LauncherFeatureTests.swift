import XCTest
import Carbon.HIToolbox
@testable import LaunchpadPlus

@MainActor
final class LauncherFeatureTests: BaseTestCase {
   private var folder: URL!

   override func setUp() {
      super.setUp()
      SettingsManager.shared.settings = LaunchpadSettings()
      folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
      try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
   }

   override func tearDown() {
      try? FileManager.default.removeItem(at: folder)
      super.tearDown()
   }

   // MARK: - Settings

   func testSettingsOfOlderVersionsKeepTheirValues() throws {
      let old = #"{"columns":9,"productKey":"Plus+","customAppLocations":["/opt/apps"],"rows":6}"#
      let settings = try LaunchpadSettings.decode(from: Data(old.utf8))
      XCTAssertTrue(settings.isActivated)
      XCTAssertEqual(settings.columns, 9)
      XCTAssertEqual(settings.customAppLocations, ["/opt/apps"])
      XCTAssertEqual(settings.layoutMode, .paged)
   }

   func testInvalidGridSizesAreLimited() throws {
      let settings = try LaunchpadSettings.decode(from: Data(#"{"columns":0,"rows":500}"#.utf8))
      XCTAssertEqual(settings.columns, 2)
      XCTAssertEqual(settings.rows, 15)
   }

   func testNewSettingsSurviveSaving() throws {
      var settings = LaunchpadSettings()
      settings.hotKey = HotKey(keyCode: UInt16(kVK_Space), flags: [.option], characters: " ")
      settings.displayMargins = ["Display": 120]
      settings.sortOrder = .name
      XCTAssertEqual(try LaunchpadSettings.decode(from: JSONEncoder().encode(settings)), settings)
   }

   // MARK: - Layout

   func testSortingAndLaunchingKeepsCustomLayout() {
      appManager.loadAppGridItems(appsPerPage: 20)
      appManager.edit(appsPerPage: 20) { $0[0].reverse() }
      let layout = appManager.pages.joined().map(\.path)

      appManager.sortItems(by: .installDate, appsPerPage: 20)
      appManager.incrementOpenCount(forPath: layout[0])
      appManager.sortItems(by: .defaultLayout, appsPerPage: 20)

      XCTAssertEqual(appManager.pages.joined().map(\.path), layout)
      XCTAssertEqual(appManager.pages[0][0].openCount, 1)
   }

   func testFolderRenamedWhileSortedIsSaved() throws {
      appManager.loadAppGridItems(appsPerPage: 20)
      let items = appManager.pages[0]
      appManager.edit(appsPerPage: 20) {
         GridEditor.combine([items[0].id], onto: items[1].id, newFolderName: "Old", capacity: 20, keepSlots: false, in: &$0)
      }
      appManager.sortItems(by: .name, appsPerPage: 20)
      var renamed = try XCTUnwrap(appManager.pages.joined().compactMap(\.folder).first)
      renamed.name = "Renamed"
      appManager.updateFolder(renamed)
      appManager.saveAppGridItems()
      appManager.sortItems(by: .defaultLayout, appsPerPage: 20)
      XCTAssertEqual(appManager.pages.joined().compactMap(\.folder).map(\.name), ["Renamed"])
   }

   func testReorganizeCanBeUndone() {
      appManager.loadAppGridItems(appsPerPage: 20)
      appManager.edit(appsPerPage: 20) { $0[0].reverse() }
      let layout = appManager.pages.joined().map(\.path)
      for rule in ReorganizeRule.allCases {
         appManager.reorganize(by: rule, appsPerPage: 20)
         XCTAssertEqual(Set(appManager.pages.joined().map(\.path)), Set(layout), "\(rule)")
         appManager.undoReorganize(appsPerPage: 20)
         XCTAssertEqual(appManager.pages.joined().map(\.path), layout, "\(rule)")
      }
   }

   func testBackupRestoresEverything() throws {
      appManager.loadAppGridItems(appsPerPage: 20)
      let path = appManager.pages[0][0].path
      appManager.renameApp(path: path, to: "My App")
      appManager.edit(appsPerPage: 20) { $0[0].reverse() }
      let layout = appManager.pages.joined().map(\.name)
      let file = folder.appendingPathComponent("backup.json")
      try appManager.exportBackup(to: file)

      appManager.renameApp(path: path, to: "")
      appManager.clearAppGridItems(appsPerPage: 20)
      XCTAssertNotEqual(appManager.pages.joined().map(\.name), layout)
      try appManager.importBackup(from: file, appsPerPage: 20)
      XCTAssertEqual(appManager.pages.joined().map(\.name), layout)
      appManager.renameApp(path: path, to: "")
   }

   func testMalformedImportsDoNotCrashOrChangeAnything() throws {
      appManager.loadAppGridItems(appsPerPage: 20)
      let layout = appManager.pages.joined().map(\.path)
      let file = folder.appendingPathComponent("bad.json")
      for content in ["{}", "[]", "nonsense", "[1,2]"] {
         try content.write(to: file, atomically: true, encoding: .utf8)
         XCTAssertThrowsError(try appManager.importBackup(from: file, appsPerPage: 20), content)
      }
      try #"[{"type":"app"},{"type":"folder","apps":[{}]},{"type":"app","path":5,"page":"x"}]"#.write(to: file, atomically: true, encoding: .utf8)
      try appManager.importBackup(from: file, appsPerPage: 20)
      XCTAssertEqual(Set(appManager.pages.joined().map(\.path)), Set(layout))
   }

   func testHidingAppInsideFolder() throws {
      appManager.loadAppGridItems(appsPerPage: 20)
      let items = appManager.pages[0]
      appManager.edit(appsPerPage: 20) {
         GridEditor.combine([items[0].id], onto: items[1].id, newFolderName: "F", capacity: 20, keepSlots: false, in: &$0)
      }
      appManager.hideApp(path: items[0].path)
      XCTAssertEqual(appManager.pages.joined().compactMap(\.folder).first?.apps.map(\.path), [items[1].path])
   }

   // MARK: - Search

   func testSearch() {
      func app(_ name: String, _ file: String? = nil) -> AppInfo { createMockApp(name: name, path: "/Applications/\(file ?? name).app", page: 0) }
      let apps = [app("Visual Studio Code"), app("Számológép", "Calculator"), app("计算器", "Jisuanqi"), app("Xcode"), app("Codex")]
      func names(_ query: String) -> [String] { SearchHelper.search(query, in: apps).map(\.name) }
      XCTAssertEqual(names("code"), ["Codex", "Visual Studio Code", "Xcode"])
      XCTAssertEqual(names("vsc"), ["Visual Studio Code"])
      XCTAssertEqual(names("szamolo"), ["Számológép"])
      XCTAssertEqual(names("calc"), ["Számológép"])
      XCTAssertEqual(names("ji suan"), ["计算器"])
      XCTAssertEqual(names("jsq"), ["计算器"])
      XCTAssertEqual(names("  "), [])
   }

   // MARK: - Uninstalling

   func testRelatedFilesOnlyMatchTheExactIdentifier() throws {
      for path in ["Caches/com.a.app", "Caches/com.a.app2", "Preferences/com.a", "Containers/com.a.app"] {
         try FileManager.default.createDirectory(at: folder.appendingPathComponent(path), withIntermediateDirectories: true)
      }
      let found = Uninstaller.relatedFiles(bundleId: "com.a.app", library: folder).map(\.lastPathComponent)
      XCTAssertEqual(found, ["com.a.app", "com.a.app"])
      for id in ["", "app", "..", "com/../..", "../com.a.app", "unknown.bundle.X"] {
         XCTAssertTrue(Uninstaller.relatedFiles(bundleId: id, library: folder).isEmpty, id)
      }
   }

   func testSystemAppsCannotBeUninstalled() {
      XCTAssertFalse(Uninstaller.canUninstall(createMockApp(name: "Calculator", path: "/System/Applications/Calculator.app", page: 0)))
   }

   // MARK: - Launching

   func testHotKeysNeedAModifierOrFunctionKey() {
      XCTAssertNil(HotKey(keyCode: UInt16(kVK_ANSI_A), flags: [], characters: "a"))
      XCTAssertNil(HotKey(keyCode: UInt16(kVK_ANSI_A), flags: [.shift], characters: "A"))
      XCTAssertEqual(HotKey(keyCode: UInt16(kVK_F4), flags: [], characters: nil)?.displayName, "F4")
      XCTAssertEqual(HotKey(keyCode: UInt16(kVK_ANSI_A), flags: [.command, .option], characters: "a")?.displayName, "⌥⌘A")
   }

   func testHotCorners() {
      let frame = CGRect(x: 0, y: 0, width: 1000, height: 800)
      XCTAssertTrue(HotCorner.topLeft.contains(CGPoint(x: 0, y: 800), in: frame))
      XCTAssertFalse(HotCorner.topLeft.contains(CGPoint(x: 500, y: 800), in: frame))
      XCTAssertTrue(HotCorner.bottomRight.contains(CGPoint(x: 999, y: 0), in: frame))
      XCTAssertFalse(HotCorner.none.contains(.zero, in: frame))
   }

   func testPinchFiresOncePerGesture() {
      func fingers(_ radius: Double, _ count: Int = 5) -> [CGPoint] {
         (0..<count).map { CGPoint(x: 0.5 + radius * cos(Double($0)), y: 0.5 + radius * sin(Double($0))) }
      }
      var detector = PinchDetector()
      XCTAssertEqual([0.3, 0.25, 0.2, 0.12, 0.1, 0.08, 0.2, 0.3].compactMap { detector.update(fingers($0)) }, [.pinch])
      XCTAssertNil(detector.update([]))
      XCTAssertEqual([0.3, 0.1].compactMap { detector.update(fingers($0)) }, [.pinch])
      XCTAssertNil(detector.update([]))
      XCTAssertEqual([0.1, 0.13, 0.17, 0.25, 0.1].compactMap { detector.update(fingers($0)) }, [.spread])
      var twoFingers = PinchDetector()
      XCTAssertEqual([0.3, 0.1, 0.3].compactMap { twoFingers.update(fingers($0, 2)) }, [])
      var landing = PinchDetector()
      XCTAssertNil(landing.update(fingers(0.12, 4)))
      XCTAssertNil(landing.update(fingers(0.2, 5)), "a fifth finger touching down is not a spread")
   }

   func testHotCornerFiresOncePerVisit() {
      let screens = [CGRect(x: 0, y: 0, width: 1000, height: 800)]
      var detector = CornerDetector()
      func move(_ x: CGFloat, _ y: CGFloat) -> Bool { detector.update(CGPoint(x: x, y: y), corner: .topLeft, screens: screens) }
      XCTAssertFalse(move(500, 400))
      XCTAssertTrue(move(0, 800))
      XCTAssertFalse(move(10, 790), "trembling")
      XCTAssertFalse(move(0, 800))
      XCTAssertFalse(move(100, 700))
      XCTAssertTrue(move(0, 800), "second visit")
   }

   func testDockEntryIsOnlyAddedOnce() throws {
      let tiles = try XCTUnwrap(AppActions.dockTiles([], adding: "/Applications/My App.app"))
      XCTAssertEqual(tiles.count, 1)
      XCTAssertNil(AppActions.dockTiles(tiles, adding: "/Applications/My App.app"))
   }

   func testAllStringsAreTranslated() throws {
      let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().appendingPathComponent("Launchpad")
      let helper = try String(contentsOf: root.appendingPathComponent("Utilities/LocalizationHelper.swift"), encoding: .utf8)
      let keys = Set(helper.matches(of: #/"(\w+)"\.localized/#).map { String($0.1) })
      for language in ["en", "hu"] {
         let table = try XCTUnwrap(NSDictionary(contentsOf: root.appendingPathComponent("\(language).lproj/Localizable.strings")) as? [String: String])
         XCTAssertEqual(keys.subtracting(table.keys), [], language)
      }
   }
}
