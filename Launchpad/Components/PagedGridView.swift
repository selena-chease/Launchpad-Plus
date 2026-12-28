import AppKit
import SwiftUI

struct PagedGridView: View {
   let pages: [[AppGridItem]]
   let settings: LaunchpadSettings
   @ObservedObject var state: LauncherState

   @State private var searchResults: [AppInfo] = []
   @State private var searchIndex = 0
   @State private var folderIndex: Int?
   @State private var pager = PagerOffset()
   @State private var input = PagerInput()
   @State private var eventMonitor: Any?

   private var lastPage: Int { pages.count }
   private var isPaged: Bool { settings.layoutMode == .paged }
   private var openFolder: Folder? {
      state.openFolderId.flatMap { id in pages.joined().first { $0.id == id }?.folder }
   }

   var body: some View {
      ZStack {
         VStack(spacing: 0) {
            SearchBarView(
               searchText: $state.searchText,
               sortOrder: settings.sortOrder,
               onSortChange: handleSort,
               onSettingsOpen: { state.showSettings = true },
               transparency: settings.transparency,
               showIcons: settings.showIconsInSearch
            )

            GeometryReader { geo in
               let layout = LayoutMetrics(
                  size: geo.size, columns: settings.columns, rows: settings.rows, iconSize: settings.iconSize,
                  margin: settings.windowMode ? 0 : settings.margin(for: state.displayName), showLabels: settings.showLabels
               )
               ZStack {
                  // The grid stays in place during a search, so its position is kept
                  grid(size: geo.size, layout: layout)
                     .opacity(state.searchText.isEmpty ? 1 : 0)
                     .allowsHitTesting(state.searchText.isEmpty)

                  if !state.searchText.isEmpty {
                     SearchResultsView(apps: searchResults, settings: settings, layout: layout, selectedIndex: searchIndex)
                  }
               }
               .onAppear { input.pageWidth = geo.size.width }
               .onChange(of: geo.size.width) { _, width in input.pageWidth = width }
            }
            .opacity(state.openFolderId != nil || state.selectedCategory != nil ? LaunchpadConstants.dimmedOpacity : 1)

            if isPaged {
               PageIndicatorView(currentPage: $state.currentPage, pageCount: lastPage + 1)
                  .opacity(state.searchText.isEmpty && !state.hasOverlay ? 1 : 0)
            }
         }

         if isPaged && state.searchText.isEmpty && !state.hasOverlay {
            HStack {
               DropZoneView(isLeading: true, isEnabled: state.currentPage > 1, transparency: settings.transparency) { turnPage(-1) }
               Spacer().allowsHitTesting(false)
               DropZoneView(isLeading: false, isEnabled: true, transparency: settings.transparency) { turnPage(1, createPage: true) }
            }
            // Only there during a drag; otherwise it would take clicks from the outer icons
            .allowsHitTesting(NSEvent.pressedMouseButtons != 0 || state.draggedItem != nil)
         }

         if let folder = openFolder {
            FolderDetailView(folder: folder, settings: settings, state: state, selectedIndex: folderIndex)
               .transition(.scale(scale: 0.85).combined(with: .opacity))
         }

         if let category = state.selectedCategory {
            CategoryDetailView(category: category, allApps: pages.joined().flatMap(\.allApps), settings: settings, state: state)
               .transition(.scale(scale: 0.85).combined(with: .opacity))
         }
      }
      .onAppear(perform: startEventMonitoring)
      .onDisappear(perform: stopEventMonitoring)
      .onChange(of: state.searchText) { updateSearch() }
      .onChange(of: pages) { updateSearch(keepSelection: true) }
      .onChange(of: state.openFolderId) { folderIndex = nil }
      .onChange(of: state.openings) { resetPager() }
   }

   // MARK: - Grid

   @ViewBuilder
   private func grid(size: CGSize, layout: LayoutMetrics) -> some View {
      if isPaged {
         OffsetView(pager: pager) {
            HStack(spacing: 0) {
               ForEach(0...lastPage, id: \.self) { page in
                  Group {
                     // Only the visible page and its neighbours exist
                     if abs(page - state.currentPage) > 1 {
                        Color.clear
                     } else if page == 0 {
                        CategoryPageView(allApps: pages.joined().flatMap(\.allApps), settings: settings)
                     } else {
                        SinglePageView(items: pages[page - 1], page: page - 1, layout: layout, settings: settings, state: state)
                     }
                  }
                  .frame(width: size.width, height: size.height)
               }
            }
            .offset(x: -CGFloat(state.currentPage) * size.width)
            .animation(LaunchpadConstants.springAnimation, value: state.currentPage)
         }
         .frame(width: size.width, height: size.height, alignment: .leading)
         .clipped()
      } else {
         ScrollingGridView(pages: pages, layout: layout, settings: settings, state: state)
      }
   }

   private func handleSort(_ order: SortOrder) {
      var updated = settings
      updated.sortOrder = order
      SettingsManager.shared.saveSettings(newSettings: updated)
      state.selection = []
      withAnimation(LaunchpadConstants.springAnimation) {
         AppManager.shared.sortItems(by: order, appsPerPage: settings.appsPerPage)
         state.currentPage = min(max(state.currentPage, 1), AppManager.shared.pages.count)
      }
   }

   private func updateSearch(keepSelection: Bool = false) {
      state.currentPage = min(state.currentPage, lastPage)
      guard !state.searchText.isEmpty else {
         searchResults = []
         return
      }
      if state.openFolderId != nil { state.openFolder(nil) }
      state.selectedCategory = nil

      var apps = pages.joined().flatMap(\.allApps)
      if settings.showHiddenInSearch { apps += AppManager.shared.getHiddenApps() }
      var results = SearchHelper.search(state.searchText, in: apps)
      // A folder's name finds everything in it
      let found = Set(results.map(\.path))
      results += pages.joined().compactMap(\.folder)
         .filter { SearchHelper.matches(state.searchText, name: $0.name) }
         .flatMap(\.apps).filter { !found.contains($0.path) }
      searchResults = results
      searchIndex = keepSelection ? min(searchIndex, max(results.count - 1, 0)) : 0
   }

   // MARK: - Page turning

   private func turnPage(_ step: Int, createPage: Bool = false) {
      let target = state.currentPage + step
      if createPage && target > lastPage && AppManager.shared.sortOrder == .defaultLayout {
         // One empty page is enough; it disappears again if nothing is dropped there
         guard pages.last?.isEmpty == false else { return }
         AppManager.shared.pages.append([])
         withAnimation(LaunchpadConstants.springAnimation) { state.currentPage = target }
         return
      }
      withAnimation(LaunchpadConstants.springAnimation) {
         state.currentPage = min(max(target, 0), lastPage)
         pager.value = 0
      }
   }

   private func resetPager() {
      pager.value = 0
      input.reset()
   }

   private func follow(_ distance: CGFloat) {
      // Rubber band beyond the first and last page
      let isAtEnd = (state.currentPage == 0 && distance > 0) || (state.currentPage == lastPage && distance < 0)
      pager.value = isAtEnd ? distance / 3 : min(max(distance, -input.pageWidth), input.pageWidth)
   }

   private func settle(velocity: CGFloat, threshold: CGFloat) {
      let distance = pager.value
      if distance < -threshold || velocity < -12 && distance < 0 {
         turnPage(1)
      } else if distance > threshold || velocity > 12 && distance > 0 {
         turnPage(-1)
      } else {
         withAnimation(LaunchpadConstants.springAnimation) { pager.value = 0 }
      }
   }

   // MARK: - Events

   private func startEventMonitoring() {
      guard eventMonitor == nil else { return }
      let events: NSEvent.EventTypeMask = [.scrollWheel, .keyDown, .flagsChanged, .leftMouseDown, .leftMouseDragged, .leftMouseUp, .otherMouseDown]
      eventMonitor = NSEvent.addLocalMonitorForEvents(matching: events) { event in
         // Dialogs and panels have their own windows
         guard event.window === LauncherWindowController.shared.window, event.window?.attachedSheet == nil else { return event }
         switch event.type {
         case .scrollWheel: return handleScroll(event)
         case .keyDown: return handleKey(event)
         case .flagsChanged: handleFlags(event)
         case .leftMouseDown, .leftMouseDragged, .leftMouseUp: handleMouse(event)
         case .otherMouseDown: return handleSideButton(event)
         default: break
         }
         return event
      }
   }

   private func stopEventMonitoring() {
      if let eventMonitor { NSEvent.removeMonitor(eventMonitor) }
      eventMonitor = nil
   }

   // The monitor keeps the first version of this view, so handlers must read the current values from the managers
   private var canTurnPages: Bool {
      let settings = SettingsManager.shared.settings
      return settings.layoutMode == .paged && state.searchText.isEmpty && !state.hasOverlay
   }

   private func handleScroll(_ event: NSEvent) -> NSEvent? {
      guard canTurnPages else { return event }
      let live = current
      let settings = live.settings
      let deltaX = event.scrollingDeltaX, deltaY = event.scrollingDeltaY

      // Trackpad: the page follows the fingers
      if event.phase != [] || event.momentumPhase != [] {
         guard event.momentumPhase == [] else { return input.isVertical && state.currentPage == 0 ? event : nil }
         if event.phase.contains(.began) || event.phase.contains(.mayBegin) {
            input.beginSwipe()
         }
         if !input.hasDirection && (deltaX != 0 || deltaY != 0) {
            input.hasDirection = true
            input.isVertical = abs(deltaY) > abs(deltaX)
         }
         // The categories scroll vertically themselves
         if input.isVertical && state.currentPage == 0 { return event }
         let delta = input.isVertical ? deltaY : deltaX
         if event.phase.contains(.changed) || event.phase.contains(.began) {
            input.distance += delta
            input.velocity = delta
            live.follow(input.distance)
         } else if event.phase.contains(.ended) || event.phase.contains(.cancelled) {
            live.settle(velocity: input.velocity, threshold: settings.scrollActivationThreshold)
            input.beginSwipe()
         }
         return nil
      }

      // Mouse wheel: one page per turn, then wait for the debounce interval
      let isVertical = abs(deltaY) > abs(deltaX)
      if isVertical && state.currentPage == 0 { return event }
      let now = Date()
      guard now.timeIntervalSince(input.lastPageTurn) >= settings.scrollDebounceInterval else { return nil }
      if now.timeIntervalSince(input.lastWheelEvent) > 0.3 { input.wheelDistance = 0 }
      input.lastWheelEvent = now
      // Wheels without precise deltas report lines
      input.wheelDistance += (isVertical ? deltaY : deltaX) * (event.hasPreciseScrollingDeltas ? 1 : 40)
      if abs(input.wheelDistance) >= settings.scrollActivationThreshold {
         live.turnPage(input.wheelDistance < 0 ? 1 : -1)
         input.wheelDistance = 0
         input.lastPageTurn = now
      }
      return nil
   }

   private func handleMouse(_ event: NSEvent) {
      switch event.type {
      case .leftMouseDown:
         // Whatever was dragged before, that drag is over
         state.endDrag()
         state.didSwipe = false
         input.isMouseSwipe = canTurnPages && state.hoveredItem == nil && !state.isEditMode
         input.distance = 0
      case .leftMouseDragged where input.isMouseSwipe && state.draggedItem == nil:
         input.distance += event.deltaX
         input.velocity = event.deltaX
         if abs(input.distance) > LaunchpadConstants.dragInitiationThreshold {
            state.didSwipe = true
            current.follow(input.distance)
         }
      case .leftMouseUp where input.isMouseSwipe:
         input.isMouseSwipe = false
         if pager.value != 0 { current.settle(velocity: input.velocity, threshold: max(input.pageWidth * 0.15, 60)) }
      default:
         break
      }
   }

   private func handleSideButton(_ event: NSEvent) -> NSEvent? {
      guard canTurnPages, event.buttonNumber == 3 || event.buttonNumber == 4 else { return event }
      current.turnPage(event.buttonNumber == 3 ? -1 : 1)
      return nil
   }

   private func handleFlags(_ event: NSEvent) {
      let isEditMode = event.modifierFlags.intersection([.option, .command, .control, .shift]) == .option && !state.showSettings
      if isEditMode != state.isEditMode { state.isEditMode = isEditMode }
   }

   private func handleKey(_ event: NSEvent) -> NSEvent? {
      if state.isRecordingHotKey { return event }
      // Return and the arrow keys belong to the input method while composing
      if let editor = event.window?.firstResponder as? NSTextView, editor.hasMarkedText() { return event }

      let live = current
      let command = event.modifierFlags.contains(.command)
      if event.keyCode == KeyCodeConstants.escape {
         live.handleEscape()
         return nil
      }
      if state.showSettings || state.isEditingName { return event }

      switch event.keyCode {
      case KeyCodeConstants.leftArrow, KeyCodeConstants.rightArrow, KeyCodeConstants.upArrow, KeyCodeConstants.downArrow:
         return live.handleArrow(event.keyCode, command: command) ? nil : event
      case KeyCodeConstants.r where command:
         AppManager.shared.refreshApps(appsPerPage: live.settings.appsPerPage)
         return nil
      case KeyCodeConstants.enter, KeyCodeConstants.keypadEnter:
         live.handleReturn()
         return nil
      default:
         return event
      }
   }

   /// This view with the values of right now
   private var current: PagedGridView {
      var view = self
      view.update(pages: AppManager.shared.pages, settings: SettingsManager.shared.settings)
      return view
   }

   private mutating func update(pages: [[AppGridItem]], settings: LaunchpadSettings) {
      let old = self
      self = PagedGridView(pages: pages, settings: settings, state: state)
      _searchResults = old._searchResults
      _searchIndex = old._searchIndex
      _folderIndex = old._folderIndex
      _pager = old._pager
      _input = old._input
      _eventMonitor = old._eventMonitor
   }

   private func handleEscape() {
      if state.showSettings {
         state.showSettings = false
      } else if !state.searchText.isEmpty {
         state.searchText = ""
      } else if state.isEditingName {
         NSApp.keyWindow?.makeFirstResponder(nil)
      } else if state.openFolderId != nil {
         state.openFolder(nil)
      } else if state.selectedCategory != nil {
         withAnimation(LaunchpadConstants.springAnimation) { state.selectedCategory = nil }
      } else if !state.selection.isEmpty {
         state.selection = []
      } else {
         AppLauncher.exit()
      }
   }

   private func handleArrow(_ key: UInt16, command: Bool) -> Bool {
      if !state.searchText.isEmpty {
         guard !command, !searchResults.isEmpty else { return false }
         searchIndex = move(key, from: searchIndex, count: searchResults.count, columns: settings.columns)
         return true
      }
      if let folder = openFolder {
         let columns = FolderDetailView.columns(for: folder, settings: settings)
         folderIndex = folderIndex.map { move(key, from: $0, count: folder.apps.count, columns: columns) } ?? 0
         return true
      }
      guard state.selectedCategory == nil else { return true }
      if settings.layoutMode == .scroll {
         guard command, key == KeyCodeConstants.upArrow || key == KeyCodeConstants.downArrow else { return false }
         state.scrollTarget = key == KeyCodeConstants.upArrow ? .top : .bottom
      } else if key == KeyCodeConstants.leftArrow {
         turnPage(-1)
      } else if key == KeyCodeConstants.rightArrow {
         turnPage(1)
      }
      return true
   }

   private func move(_ key: UInt16, from index: Int, count: Int, columns: Int) -> Int {
      switch key {
      case KeyCodeConstants.leftArrow: return NavigationHelper.navigateLeft(currentIndex: index, itemCount: count)
      case KeyCodeConstants.rightArrow: return NavigationHelper.navigateRight(currentIndex: index, itemCount: count)
      case KeyCodeConstants.upArrow: return NavigationHelper.navigateUp(currentIndex: index, itemCount: count, columns: columns)
      default: return NavigationHelper.navigateDown(currentIndex: index, itemCount: count, columns: columns)
      }
   }

   private func handleReturn() {
      if !state.searchText.isEmpty {
         guard searchResults.indices.contains(searchIndex) else { return }
         AppLauncher.launch(path: searchResults[searchIndex].path)
      } else if let folder = openFolder {
         guard let folderIndex, folder.apps.indices.contains(folderIndex) else { return }
         AppLauncher.launch(path: folder.apps[folderIndex].path)
      } else if let category = state.selectedCategory {
         let apps = CategoryManager.shared.getAppsForCategory(category: category, from: pages.joined().flatMap(\.allApps))
         AppLauncher.launch(paths: apps.map(\.path))
      } else if !state.selection.isEmpty {
         let apps = pages.joined().filter { state.selection.contains($0.id) }.flatMap(\.allApps)
         AppLauncher.launch(paths: apps.map(\.path))
      }
   }
}

/// Gesture bookkeeping that never needs to redraw anything
@MainActor
final class PagerInput {
   var pageWidth: CGFloat = 0
   var distance: CGFloat = 0
   var velocity: CGFloat = 0
   var hasDirection = false
   var isVertical = false
   var isMouseSwipe = false
   var wheelDistance: CGFloat = 0
   var lastWheelEvent = Date.distantPast
   var lastPageTurn = Date.distantPast

   func beginSwipe() {
      distance = 0
      velocity = 0
      hasDirection = false
   }

   func reset() {
      beginSwipe()
      isMouseSwipe = false
      wheelDistance = 0
   }
}

/// Moves its content without evaluating it again
struct OffsetView<Content: View>: View {
   @ObservedObject var pager: PagerOffset
   private let content: Content

   init(pager: PagerOffset, @ViewBuilder content: () -> Content) {
      self.pager = pager
      self.content = content()
   }

   var body: some View {
      content.offset(x: pager.value)
   }
}
