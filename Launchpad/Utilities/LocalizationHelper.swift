import Foundation

extension String {
   /// Returns the localized version of the string
   var localized: String {
      return NSLocalizedString(self, comment: "")
   }
   
   /// Returns the localized version of the string with arguments
   func localized(_ arguments: CVarArg...) -> String {
      return String(format: NSLocalizedString(self, comment: ""), arguments: arguments)
   }
}

/// Localization helper for common strings
struct L10n {
   // MARK: - General
   static let cancel = "cancel".localized
   static let apply = "apply".localized
   static let ok = "ok".localized

   // MARK: - Settings View
   static let settingsTitle = "settings_title".localized
   static let support = "support".localized
   static let supportGitHub = "support_github".localized
   static let supportCoffee = "support_coffee".localized
   static let grid = "grid".localized
   static let gridSize = "grid_size".localized
   static let folders = "folders".localized
   static let columnsByRows = "columns_by_rows".localized
   static let iconsAndNames = "icons_and_names".localized
   static let windowAndMargin = "window_and_margin".localized
   static let general = "general".localized
   static let animationAndScrolling = "animation_and_scrolling".localized
   static let keysAndGestures = "keys_and_gestures".localized
   static let displayAndIcons = "display_and_icons".localized
   static let permissionNeeded = "permission_needed".localized
   static let customImage = "custom_image".localized
   static let chooseButton = "choose_button".localized
   static let addButton = "add_button".localized
   static let exportButton = "export_button".localized
   static let importButton = "import_button".localized
   static let importAction = "import_action".localized
   static let clearButton = "clear_button".localized
   static let clearAllAppsHint = "clear_all_apps_hint".localized
   static let refreshButton = "refresh_button".localized
   static let removeLocation = "remove_location".localized
   static let resetToDefaults = "reset_to_defaults".localized
   static let resetMessage = "reset_message".localized
   static let automatic = "automatic".localized
   static let moveUp = "move_up".localized
   static let moveDown = "move_down".localized
   static let features = "features".localized
   
   // MARK: - Layout Settings
   static let layout = "layout".localized
   static let columns = "columns".localized
   static let rows = "rows".localized
   static let iconSize = "icon_size".localized
   static let margin = "margin".localized
   static let dropAnimationDelay = "drop_animation_delay".localized
   static let pageScrollDebounce = "page_scroll_debounce".localized
   static let pageScrollThreshold = "page_scroll_threshold".localized
   static let showDock = "show_dock".localized
   static let startAtLogin = "start_at_login".localized
   static let resetOnRelaunch = "reset_on_relaunch".localized
   static let showIconsInSearch = "show_icons_in_search".localized
   static let enableIconAnimation = "enable_icon_animation".localized
   static let transparency = "transparency".localized
   static let labelFontColor = "label_font_color".localized
   
   // MARK: - Actions Settings
   static let actions = "actions".localized
   static let layoutManagement = "layout_management".localized
   static let exportLayout = "export_layout".localized
   static let importLayout = "import_layout".localized
   static let importFromOldLaunchpad = "import_from_old_launchpad".localized
   static let clearAllApps = "clear_all_apps".localized
   static let refreshApps = "refresh_apps".localized
   static let applicationControl = "application_control".localized
   static let forceQuit = "force_quit".localized
   
   // MARK: - Alerts and Confirmations
   static let clearAllAppsTitle = "clear_all_apps_title".localized
   static let clearAllAppsMessage = "clear_all_apps_message".localized
   static let clear = "clear".localized
   static let importSuccess = "import_success".localized
   static let importSuccessMessage = "import_success_message".localized
   static let importFailed = "import_failed".localized
   static let importFailedMessage = "import_failed_message".localized
   static let exportSuccess = "export_success".localized
   static let exportFailed = "export_failed".localized
   
   // MARK: - Search
   static let searchPlaceholder = "search_placeholder".localized
   static let noAppsFound = "no_apps_found".localized
   static let sortBy = "sort_by".localized
   static let sortByDefault = "sort_by_default".localized
   static let sortByName = "sort_by_name".localized
   static let sortByType = "sort_by_type".localized
   static let sortByLastOpened = "sort_by_last_opened".localized
   static let sortByInstallDate = "sort_by_install_date".localized
   static let sortByMostOpened = "sort_by_most_opened".localized
   
   // MARK: - Folder Management
   static let untitledFolder = "untitled_folder".localized
   static let newFolder = "new_folder".localized
   
   // MARK: - Category Management
   static let categories = "categories".localized
   static let untitledCategory = "untitled_category".localized
   static let manageCategories = "manage_categories".localized
   static let deleteCategory = "delete_category".localized
   static let deleteCategoryTitle = "delete_category_title".localized
   static let deleteCategoryMessage = "delete_category_message".localized
   static let openAllApps = "open_all_apps".localized
   static let noCategories = "no_categories".localized
   static let noCategoriesTitle = "no_categories_title".localized
   static let noCategoriesSubtitle = "no_categories_subtitle".localized
   static let categoriesDescription = "categories_description".localized
   static let createCategory = "create_category".localized
   static let categoryName = "category_name".localized
   static let allApps = "all_apps".localized
   
   // MARK: - Activation Settings
   static let activation = "activation".localized
   static let productKey = "product_key".localized
   static let enterProductKey = "enter_product_key".localized
   static let activate = "activate".localized
   static let activationStatus = "activation_status".localized
   static let activated = "activated".localized
   static let notActivated = "not_activated".localized
   static let invalidProductKey = "invalid_product_key".localized
   static let activationSuccessful = "activation_successful".localized
   static let purchasePrompt = "purchase_prompt".localized
   static let purchaseLicense = "purchase_license".localized
   
   // MARK: - Locations Settings
   static let locations = "locations".localized
   static let locationsDescription = "locations_description".localized
   static let customLocations = "custom_locations".localized
   static let noCustomLocations = "no_custom_locations".localized
   static let addLocation = "add_location".localized
   static let locationPlaceholder = "location_placeholder".localized
   static let invalidLocation = "invalid_location".localized
   static let locationDoesNotExist = "location_does_not_exist".localized
   static let locationNotDirectory = "location_not_directory".localized
   static let locationAlreadyAdded = "location_already_added".localized
   static let selectFolderMessage = "select_folder_message".localized
   
   // MARK: - Hidden Apps
   static let hiddenApps = "hidden_apps".localized
   static let hideApp = "hide_app".localized
   static let unhideApp = "unhide_app".localized
   static let noHiddenApps = "no_hidden_apps".localized
   static let hiddenAppsDescription = "hidden_apps_description".localized
   static let unhideAllApps = "unhide_all_apps".localized
   
   // MARK: - Background Settings
   static let appearance = "appearance".localized
   static let color = "color".localized
   static let accentColor = "accent_color".localized
   static let accentFollowsSystem = "accent_follows_system".localized
   static let accentHint = "accent_hint".localized
   static let systemColor = "system_color".localized
   static let appIcon = "app_icon".localized
   static let iconLight = "icon_light".localized
   static let iconDark = "icon_dark".localized
   static let iconMidnight = "icon_midnight".localized
   static let iconSunset = "icon_sunset".localized
   static let iconEmerald = "icon_emerald".localized
   static let iconRocket = "icon_rocket".localized
   static let background = "background".localized
   static let backgroundType = "background_type".localized
   static let backgroundDefault = "background_default".localized
   static let backgroundWallpaper = "background_wallpaper".localized
   static let backgroundCustom = "background_custom".localized
   static let backgroundBlur = "background_blur".localized
   static let selectImageMessage = "select_image_message".localized
   static let imageNotFound = "image_not_found".localized

   // MARK: - Launching, Menus and Layout Modes
   static let openLauncher = "open_launcher".localized
   static let settingsMenu = "settings_menu".localized
   static let quit = "quit".localized
   static let openSelected = "open_selected".localized
   static let groupSelected = "group_selected".localized
   static let hideSelected = "hide_selected".localized
   static let showInFinder = "show_in_finder".localized
   static let getInfo = "get_info".localized
   static let rename = "rename".localized
   static let renameMenu = "rename_menu".localized
   static let nameField = "name_field".localized
   static let renameMessage = "rename_message".localized
   static let addToDock = "add_to_dock".localized
   static let moveToPage = "move_to_page".localized
   static let newPage = "new_page".localized
   static let openAllInFolder = "open_all_in_folder".localized
   static let dissolveFolder = "dissolve_folder".localized
   static let uninstallMenu = "uninstall_menu".localized
   static let uninstallTitle = "uninstall_title".localized
   static let uninstallMessage = "uninstall_message".localized
   static let uninstallRelated = "uninstall_related".localized
   static let moveToTrash = "move_to_trash".localized
   static let uninstallRunning = "uninstall_running".localized
   static let tidyUpPage = "tidy_up_page".localized
   static let reorganize = "reorganize".localized
   static let undoReorganize = "undo_reorganize".localized
   static let appleFirst = "apple_first".localized
   static let byColor = "by_color".localized
   static let fillGaps = "fill_gaps".localized
   static let errorTitle = "error_title".localized
   static let hotKeyTaken = "hot_key_taken".localized
   static let loginItemFailed = "login_item_failed".localized
   static let unhideAllMessage = "unhide_all_message".localized
   static let layoutMode = "layout_mode".localized
   static let layoutPaged = "layout_paged".localized
   static let layoutScroll = "layout_scroll".localized
   static let freeLayout = "free_layout".localized
   static let windowMode = "window_mode".localized
   static let showLabels = "show_labels".localized
   static let separateMargin = "separate_margin".localized
   static let closeOnEmptyClick = "close_on_empty_click".localized
   static let showHiddenInSearch = "show_hidden_in_search".localized
   static let launching = "launching".localized
   static let hotKey = "hot_key".localized
   static let recordHotKey = "record_hot_key".localized
   static let pressHotKey = "press_hot_key".localized
   static let hotCorner = "hot_corner".localized
   static let hotCornerModifier = "hot_corner_modifier".localized
   static let hotCornerConflict = "hot_corner_conflict".localized
   static let cornerNone = "corner_none".localized
   static let cornerTopLeft = "corner_top_left".localized
   static let cornerTopRight = "corner_top_right".localized
   static let cornerBottomLeft = "corner_bottom_left".localized
   static let cornerBottomRight = "corner_bottom_right".localized
   static let modifierNone = "modifier_none".localized
   static let useF4Key = "use_f4_key".localized
   static let accessibilityNeeded = "accessibility_needed".localized
   static let allowAccess = "allow_access".localized
   static let usePinchGesture = "use_pinch_gesture".localized
   static let launchScreen = "launch_screen".localized
   static let screenMouse = "screen_mouse".localized
   static let screenMain = "screen_main".localized
   static let screenDock = "screen_dock".localized
   static let showMenuBarIcon = "show_menu_bar_icon".localized
   static let showDockIcon = "show_dock_icon".localized
   static let dockMenu = "dock_menu".localized
   static let dockMenuNone = "dock_menu_none".localized
   static let dockMenuRecent = "dock_menu_recent".localized
   static let dockMenuAll = "dock_menu_all".localized
   static let open = "open".localized
}
