import AppKit
import SwiftUI

final class LauncherWindow: NSWindow {
   override var canBecomeKey: Bool { true }
   override var canBecomeMain: Bool { true }
}

@MainActor
final class LauncherWindowController: NSObject, NSWindowDelegate {
   static let shared = LauncherWindowController()

   private(set) var window: NSWindow?
   private(set) var shownAt = Date.distantPast
   private var isWindowed = false
   /// The closing animation is running
   private var isClosing = false
   private var isGestureRunning = false
   /// The running gesture moves the launcher
   private var isGestureTracked = false
   private let frameKey = "LaunchpadWindowFrame"

   private var settings: LaunchpadSettings { SettingsManager.shared.settings }

   var isVisible: Bool { window?.isVisible == true && !NSApp.isHidden }

   /// A full screen launcher covers everything even if macOS didn't make it the active app
   var isInFront: Bool { isVisible && !isClosing && (NSApp.isActive || !settings.windowMode) }

   func setup() {
      guard window == nil else { return }
      let window = LauncherWindow(contentRect: NSRect(x: 0, y: 0, width: 1000, height: 700), styleMask: .borderless, backing: .buffered, defer: false)
      window.isReleasedWhenClosed = false
      window.isOpaque = false
      window.backgroundColor = .clear
      window.titleVisibility = .hidden
      window.titlebarAppearsTransparent = true
      window.title = "Launchpad Plus"
      window.tabbingMode = .disallowed
      window.collectionBehavior = [.moveToActiveSpace, .fullScreenAuxiliary]
      window.delegate = self
      let content = NSHostingView(rootView: LauncherRootView())
      content.sizingOptions = []
      window.contentView = content
      self.window = window

      NotificationCenter.default.addObserver(self, selector: #selector(screensChanged), name: NSApplication.didChangeScreenParametersNotification, object: nil)
   }

   func show() {
      guard let window else { return }
      let wasVisible = isVisible
      shownAt = Date()
      setClosing(false)
      if !wasVisible { prepare() }
      configure()
      NSApp.unhide(nil)
      NSApp.activate(ignoringOtherApps: true)
      window.makeKeyAndOrderFront(nil)
      updateMenuBar()
      TriggerManager.shared.watchCornerWhileOpen()

      guard !wasVisible else { return LauncherTransition.shared.settle(to: 1) }
      LauncherTransition.shared.jump(to: 1)
      window.alphaValue = 0
      NSAnimationContext.runAnimationGroup { context in
         context.duration = 0.12
         window.animator().alphaValue = 1
      }
   }

   func hide() {
      guard let window else { return }
      saveFrame()
      LauncherState.shared.clearTransientState()
      window.orderOut(nil)
      NSApp.hide(nil) // gives the focus back to the previous app
      isGestureTracked = false
      setClosing(false)
      LauncherTransition.shared.jump(to: 1)
   }

   func toggle() {
      if isInFront { hide() } else { show() }
   }

   // MARK: - Trackpad gesture

   /// The launcher follows the fingers: pinching opens it, spreading closes it
   func handle(_ event: PinchDetector.Event) {
      switch event {
      case .changed(let gesture, let progress):
         if !isGestureRunning {
            isGestureRunning = true
            isGestureTracked = gesture == .pinch ? beginOpening() : isInFront
         }
         guard isGestureTracked else { return }
         LauncherTransition.shared.follow(gesture == .pinch ? progress : 1 - progress)
      case .ended(let gesture, let completed):
         let wasTracked = isGestureTracked
         isGestureRunning = false
         isGestureTracked = false
         guard wasTracked else { return }
         if (gesture == .pinch) == completed { show() } else { close() }
      }
   }

   /// Shows the window without taking the focus, because the gesture may still be cancelled
   private func beginOpening() -> Bool {
      guard let window, !isInFront else { return false }
      if isClosing {
         setClosing(false)
         return true
      }
      if isVisible {
         show() // a window behind other apps only has to come forward
         return false
      }
      shownAt = Date()
      prepare()
      configure()
      LauncherTransition.shared.jump(to: 0)
      NSApp.unhideWithoutActivation()
      window.orderFrontRegardless()
      return true
   }

   /// Finishes the closing movement, then hides
   private func close() {
      setClosing(true)
      LauncherTransition.shared.settle(to: 0) { [weak self] in self?.hide() }
   }

   /// Clicks go to whatever is behind the disappearing launcher
   private func setClosing(_ closing: Bool) {
      isClosing = closing
      window?.ignoresMouseEvents = closing
   }

   private func prepare() {
      let state = LauncherState.shared
      state.clearTransientState()
      if settings.resetOnRelaunch { state.reset() }
      AppManager.shared.updateUsageOrder(appsPerPage: settings.appsPerPage)
      state.currentPage = min(state.currentPage, AppManager.shared.pages.count)
      if !settings.isActivated { state.showSettings = true }
      state.openings += 1
      AppManager.shared.refreshIfNeeded()
   }

   /// Applies the window mode, position and surroundings from the settings
   func configure() {
      guard let window else { return }
      let state = LauncherState.shared
      guard let screen = settings.launchScreen.screen else { return }
      state.displayName = screen.localizedName

      if settings.windowMode {
         let enteringMode = !isWindowed || !window.styleMask.contains(.titled)
         isWindowed = true
         if enteringMode {
            window.styleMask = [.titled, .closable, .resizable, .fullSizeContentView]
            window.minSize = NSSize(width: 560, height: 420)
            window.level = .normal
            window.hasShadow = true
            window.setFrame(windowedFrame(on: screen), display: true)
         }
         state.insets = EdgeInsets()
      } else {
         isWindowed = false
         window.styleMask = .borderless
         window.level = .floating
         window.hasShadow = false
         window.setFrame(screen.frame, display: true)
         state.insets = Self.insets(of: screen, showDock: settings.showDock)
      }
   }

   private static func insets(of screen: NSScreen, showDock: Bool) -> EdgeInsets {
      guard showDock else {
         return EdgeInsets(top: screen.safeAreaInsets.top, leading: 0, bottom: 0, trailing: 0)
      }
      let frame = screen.frame, visible = screen.visibleFrame
      return EdgeInsets(
         top: max(frame.maxY - visible.maxY, screen.safeAreaInsets.top),
         leading: visible.minX - frame.minX,
         bottom: visible.minY - frame.minY,
         trailing: frame.maxX - visible.maxX
      )
   }

   private func windowedFrame(on screen: NSScreen) -> NSRect {
      if let saved = UserDefaults.standard.string(forKey: frameKey).map(NSRectFromString),
         saved.width >= 560, saved.height >= 420, NSScreen.screens.contains(where: { $0.visibleFrame.intersects(saved) }) {
         return saved
      }
      let visible = screen.visibleFrame
      let size = NSSize(width: min(1040, visible.width * 0.8), height: min(720, visible.height * 0.8))
      return NSRect(x: visible.midX - size.width / 2, y: visible.midY - size.height / 2, width: size.width, height: size.height)
   }

   private func saveFrame() {
      guard isWindowed, let window else { return }
      UserDefaults.standard.set(NSStringFromRect(window.frame), forKey: frameKey)
   }

   private func updateMenuBar() {
      NSMenu.setMenuBarVisible(settings.windowMode || settings.showDock)
   }

   func applySettings() {
      guard window != nil else { return }
      let policy: NSApplication.ActivationPolicy = settings.showDockIcon ? .regular : .accessory
      if NSApp.activationPolicy() != policy {
         NSApp.setActivationPolicy(policy)
      }
      if !settings.windowMode { saveFrame() }
      if isVisible {
         configure()
         updateMenuBar()
         NSApp.activate(ignoringOtherApps: true)
         window?.makeKeyAndOrderFront(nil)
      }
   }

   @objc private func screensChanged() {
      if isVisible && !settings.windowMode { configure() }
   }

   func windowShouldClose(_ sender: NSWindow) -> Bool {
      hide()
      return false
   }

   // MARK: - Application events

   func appWasActivated() {
      guard window != nil else { return }
      if !isVisible { show() }
   }

   /// A click on the Dock icon that brings a window forward must not close it as well
   func cameToFront() {
      if isVisible { shownAt = Date() }
   }

   func otherAppWasActivated() {
      guard isVisible, !settings.windowMode else { return }
      hide()
   }
}
