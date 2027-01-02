import Foundation

struct LaunchpadSettings: Codable, Equatable {
   // MARK: - Grid Layout
   var columns: Int
   var rows: Int
   var iconSize: Double
   var margin: Double
   var folderColumns: Int
   var folderRows: Int
   var categoryColumns: Int
   var categoryRows: Int

   // MARK: - Interaction & Animation
   var dropDelay: Double
   var scrollDebounceInterval: TimeInterval
   var scrollActivationThreshold: Double
   var enableIconAnimation: Bool

   // MARK: - Display & Appearance
   var showDock: Bool
   var transparency: Double
   var showIconsInSearch: Bool
   var backgroundType: BackgroundType
   var customBackgroundPath: String
   var backgroundBlur: Double
   var labelFontColor: String?

   // MARK: - Behavior
   var startAtLogin: Bool
   var resetOnRelaunch: Bool

   // MARK: - Advanced
   var productKey: String
   var customAppLocations: [String]

   // MARK: - Layout Mode
   var layoutMode: LayoutMode = .paged
   var windowMode = false
   var freeLayout = false
   var showLabels = true
   var displayMargins: [String: Double] = [:]
   var sortOrder: SortOrder = .defaultLayout

   // MARK: - Launching
   var hotKey: HotKey?
   var hotCorner: HotCorner = .none
   var hotCornerModifier: CornerModifier = .none
   var useF4Key = false
   var usePinchGesture = false
   var launchScreen: LaunchScreen = .mouse
   var showMenuBarIcon = false
   var showDockIcon = true
   var dockMenu: DockMenuContent = .recent
   var closeOnEmptyClick = true
   var showHiddenInSearch = false

   // MARK: - Color and Icon
   /// Six hexadecimal digits, or nil to follow the accent color of macOS
   var accentColor: String?
   var appIcon: AppIcon = .automatic

   // MARK: - Ranges
   static let columnRange = 2...20
   static let rowRange = 2...15
   static let folderColumnRange = 2...10
   static let folderRowRange = 1...8
   static let categoryRange = 2...4

   // MARK: - Defaults
   static let defaultColumns = 7
   static let defaultRows = 5
   static let defaultIconSize: Double = 100.0
   static let defaultMargin: Double = 20.0
   static let defaultFolderColumns = 5
   static let defaultFolderRows = 3
   static let defaultCategoryColumns = 3
   static let defaultCategoryRows = 2
   static let defaultDropDelay: Double = 0.5
   static let defaultScrollDebounceInterval: TimeInterval = 0.8
   static let defaultScrollActivationThreshold: Double = 80.0
   static let defaultTransparency: Double = 1.0
   static let defaultEnableIconAnimation = true
   static let defaultStartAtLogin = false
   static let defaultResetOnRelaunch = true
   static let defaultShowDock = true
   static let defaultShowIconsInSearch = true
   static let defaultBackgroundType: BackgroundType = .default
   static let defaultBackgroundBlur: Double = 10.0

   // MARK: - Initializer
   init(
      columns: Int = defaultColumns,
      rows: Int = defaultRows,
      iconSize: Double = defaultIconSize,
      margin: Double = defaultMargin,
      folderColumns: Int = defaultFolderColumns,
      folderRows: Int = defaultFolderRows,
      categoryColumns: Int = defaultCategoryColumns,
      categoryRows: Int = defaultCategoryRows,
      dropDelay: Double = defaultDropDelay,
      scrollDebounceInterval: TimeInterval = defaultScrollDebounceInterval,
      scrollActivationThreshold: Double = defaultScrollActivationThreshold,
      enableIconAnimation: Bool = defaultEnableIconAnimation,
      showDock: Bool = defaultShowDock,
      transparency: Double = defaultTransparency,
      showIconsInSearch: Bool = defaultShowIconsInSearch,
      backgroundType: BackgroundType = defaultBackgroundType,
      customBackgroundPath: String = "",
      backgroundBlur: Double = defaultBackgroundBlur,
      labelFontColor: String? = nil,
      startAtLogin: Bool = defaultStartAtLogin,
      resetOnRelaunch: Bool = defaultResetOnRelaunch,
      productKey: String = "",
      customAppLocations: [String] = []
   ) {
      // Layout
      self.columns = columns
      self.rows = rows
      self.iconSize = iconSize
      self.margin = margin
      self.folderColumns = folderColumns
      self.folderRows = folderRows
      self.categoryColumns = categoryColumns
      self.categoryRows = categoryRows

      // Interaction
      self.dropDelay = dropDelay
      self.scrollDebounceInterval = scrollDebounceInterval
      self.scrollActivationThreshold = scrollActivationThreshold
      self.enableIconAnimation = enableIconAnimation

      // Appearance
      self.transparency = transparency
      self.backgroundType = backgroundType
      self.customBackgroundPath = customBackgroundPath
      self.backgroundBlur = backgroundBlur
      self.labelFontColor = labelFontColor

      // Behavior
      self.showDock = showDock
      self.showIconsInSearch = showIconsInSearch
      self.startAtLogin = startAtLogin
      self.resetOnRelaunch = resetOnRelaunch

      // Advanced
      self.productKey = productKey
      self.customAppLocations = customAppLocations

      self = clamped()
   }
}
