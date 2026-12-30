import SwiftUI

struct ItemContextMenu: View {
   let item: AppGridItem
   /// Search results, folder contents and categories aren't on a page of their own
   var isInGrid = false

   private var manager: AppManager { .shared }
   private var state: LauncherState { .shared }
   private var canEdit: Bool { manager.sortOrder == .defaultLayout }
   private var affected: Set<UUID> { isInGrid ? state.affectedIds(for: item.id) : [item.id] }

   var body: some View {
      if affected.count > 1 {
         selectionMenu
      } else {
         switch item {
         case .app(let app): appMenu(app)
         case .folder(let folder): folderMenu(folder)
         case .category: EmptyView()
         }
      }
   }

   private var selectedApps: [AppInfo] {
      manager.pages.joined().filter { affected.contains($0.id) }.flatMap(\.allApps)
   }

   @ViewBuilder
   private var selectionMenu: some View {
      Button(L10n.openSelected) { AppLauncher.launch(paths: selectedApps.map(\.path)) }
      if canEdit {
         Button(L10n.groupSelected) {
            guard let target = manager.pages.joined().first(where: { affected.contains($0.id) && !$0.isFolder }) else { return }
            let ids = affected
            GridDrop.edit {
               GridEditor.combine(ids, onto: target.id, newFolderName: L10n.newFolder, capacity: GridDrop.settings.appsPerPage, keepSlots: GridDrop.usesSlots, in: &$0)
            }
            state.selection = []
         }
         moveMenu
      }
      Button(L10n.hideSelected) {
         manager.hideApps(paths: Set(selectedApps.map(\.path)))
         state.selection = []
      }
   }

   @ViewBuilder
   private func appMenu(_ app: AppInfo) -> some View {
      Button(L10n.open) { AppLauncher.launch(path: app.path) }
      Button(L10n.showInFinder) { AppActions.showInFinder(app) }
      Button(L10n.getInfo) { AppActions.getInfo(app) }
      Divider()
      Button(L10n.renameMenu) { state.renamedItem = item }
      Button(L10n.addToDock) { AppActions.addToDock(app) }
      if isInGrid && canEdit { moveMenu }
      CategoryContextMenu(app: app)
      Divider()
      if manager.hiddenAppPaths.contains(app.path) { // found by the search
         Button(L10n.unhideApp) { manager.unhideApp(path: app.path, appsPerPage: GridDrop.settings.appsPerPage) }
      } else {
         Button(L10n.hideApp) { manager.hideApp(path: app.path) }
      }
      if Uninstaller.canUninstall(app) {
         Button(L10n.uninstallMenu, role: .destructive) { state.uninstallPlan = Uninstaller.plan(for: app) }
      }
   }

   @ViewBuilder
   private func folderMenu(_ folder: Folder) -> some View {
      Button(L10n.open) { state.openFolder(folder.id) }
      Button(L10n.openAllInFolder) { AppLauncher.launch(paths: folder.apps.map(\.path)) }
      Divider()
      Button(L10n.renameMenu) { state.renamedItem = item }
      if canEdit {
         moveMenu
         Button(L10n.dissolveFolder) { GridDrop.edit { GridEditor.dissolveFolder(folder.id, in: &$0) } }
      }
   }

   @ViewBuilder
   private var moveMenu: some View {
      if GridDrop.settings.layoutMode == .paged {
         Menu(L10n.moveToPage) {
            ForEach(0...manager.pages.count, id: \.self) { page in
               Button(page < manager.pages.count ? "\(page + 1)" : L10n.newPage) {
                  let ids = affected
                  GridDrop.edit { GridEditor.move(ids, toPage: page, capacity: GridDrop.settings.appsPerPage, in: &$0) }
                  state.selection = []
               }
            }
         }
      }
   }
}

struct PageContextMenu: View {
   let page: Int?

   private var settings: LaunchpadSettings { SettingsManager.shared.settings }

   var body: some View {
      if let page, settings.freeLayout, AppManager.shared.sortOrder == .defaultLayout {
         Button(L10n.tidyUpPage) { GridDrop.edit { GridEditor.tidy(page: page, in: &$0, capacity: settings.appsPerPage) } }
      }
      Menu(L10n.reorganize) { ReorganizeButtons() }
      if AppManager.shared.previousLayout != nil {
         Button(L10n.undoReorganize) { AppManager.shared.undoReorganize(appsPerPage: settings.appsPerPage) }
      }
      Divider()
      Button(L10n.settingsMenu) { LauncherState.shared.showSettings = true }
   }
}

struct ReorganizeButtons: View {
   var body: some View {
      ForEach(ReorganizeRule.allCases, id: \.self) { rule in
         Button(title(rule)) {
            // The rearranged grid is only visible in the default order
            var settings = SettingsManager.shared.settings
            if settings.sortOrder != .defaultLayout {
               settings.sortOrder = .defaultLayout
               SettingsManager.shared.saveSettings(newSettings: settings)
            }
            withAnimation(LaunchpadConstants.springAnimation) {
               AppManager.shared.reorganize(by: rule, appsPerPage: settings.appsPerPage)
               LauncherState.shared.currentPage = 1
            }
         }
      }
   }

   private func title(_ rule: ReorganizeRule) -> String {
      switch rule {
      case .name: return L10n.sortByName
      case .appleFirst: return L10n.appleFirst
      case .dateAdded: return L10n.sortByInstallDate
      case .usage: return L10n.sortByMostOpened
      case .color: return L10n.byColor
      case .fillGaps: return L10n.fillGaps
      }
   }
}
