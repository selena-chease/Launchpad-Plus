import AppKit
import Carbon.HIToolbox

/// Recognizes when the pointer is pushed into the hot corner
struct CornerDetector {
   private var isInside = false

   /// Returns true once per visit. The pointer has to move clearly away before the corner works again,
   /// so that a trembling hand doesn't close the launcher it just opened.
   mutating func update(_ point: CGPoint, corner: HotCorner, screens: [CGRect]) -> Bool {
      if isInside {
         isInside = screens.contains { corner.contains(point, in: $0, tolerance: 40) }
         return false
      }
      isInside = screens.contains { corner.contains(point, in: $0) }
      return isInside
   }
}

/// Opens and closes the launcher with a global shortcut, a hot corner, the F4 key or a trackpad pinch
@MainActor
final class TriggerManager {
   static let shared = TriggerManager()

   private var hotKeyRef: EventHotKeyRef?
   private var hotKeyHandler: EventHandlerRef?
   private var registeredHotKey: HotKey?
   private var rejectedHotKey: HotKey?
   private var cornerMonitors: [Any] = []
   private var cornerSettings: (HotCorner, CornerModifier) = (.none, .none)
   private var cornerDetector = CornerDetector()
   private var cornerTimer: Timer?
   /// Replaceable for tests
   var pointerLocation: () -> CGPoint = { NSEvent.mouseLocation }
   private var eventTap: CFMachPort?
   private var eventTapSource: CFRunLoopSource?

   private init() {}

   func apply(_ settings: LaunchpadSettings) {
      updateHotKey(settings.hotKey)
      updateHotCorner(settings.hotCorner, modifier: settings.hotCornerModifier)
      updateF4Key(settings.useF4Key)
      PinchGestureMonitor.shared.setEnabled(settings.usePinchGesture)
   }

   // MARK: - Global shortcut

   /// Off while a new shortcut is being recorded, so that the old one can be pressed
   func suspendHotKey() {
      updateHotKey(nil)
   }

   private func updateHotKey(_ hotKey: HotKey?) {
      guard hotKey != registeredHotKey, hotKey == nil || hotKey != rejectedHotKey else { return }
      rejectedHotKey = nil
      if let hotKeyRef { UnregisterEventHotKey(hotKeyRef) }
      hotKeyRef = nil
      registeredHotKey = nil
      guard let hotKey else { return }

      if hotKeyHandler == nil {
         var eventType = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
         InstallEventHandler(GetApplicationEventTarget(), { _, _, _ in
            DispatchQueue.main.async { LauncherWindowController.shared.toggle() }
            return noErr
         }, 1, &eventType, nil, &hotKeyHandler)
      }
      let id = EventHotKeyID(signature: 0x4C504144 /* LPAD */, id: 1)
      if RegisterEventHotKey(hotKey.keyCode, hotKey.carbonModifiers, id, GetApplicationEventTarget(), 0, &hotKeyRef) == noErr {
         registeredHotKey = hotKey
      } else {
         rejectedHotKey = hotKey
         LauncherState.shared.errorMessage = String(format: L10n.hotKeyTaken, hotKey.displayName)
      }
   }

   // MARK: - Hot corner

   private func updateHotCorner(_ corner: HotCorner, modifier: CornerModifier) {
      cornerSettings = (corner, modifier)
      if corner == .none {
         cornerMonitors.forEach(NSEvent.removeMonitor)
         cornerMonitors = []
      } else if cornerMonitors.isEmpty {
         // Dragging counts too, so files can be carried to an app
         let events: NSEvent.EventTypeMask = [.mouseMoved, .leftMouseDragged]
         cornerMonitors = [
            NSEvent.addGlobalMonitorForEvents(matching: events) { event in
               let flags = event.modifierFlags
               MainActor.assumeIsolated { TriggerManager.shared.mouseMoved(flags: flags) }
            },
            NSEvent.addLocalMonitorForEvents(matching: events) { event in
               let flags = event.modifierFlags
               MainActor.assumeIsolated { TriggerManager.shared.mouseMoved(flags: flags) }
               return event
            }
         ].compactMap { $0 }
      }
      watchCornerWhileOpen()
   }

   /// macOS doesn't reliably report mouse movement over the app's own windows and the menu bar,
   /// so the pointer is checked regularly as long as the launcher is open
   func watchCornerWhileOpen() {
      guard cornerTimer == nil, cornerSettings.0 != .none else { return }
      let timer = Timer(timeInterval: 0.1, repeats: true) { _ in
         MainActor.assumeIsolated { TriggerManager.shared.checkCorner() }
      }
      timer.tolerance = 0.03
      RunLoop.main.add(timer, forMode: .common)
      cornerTimer = timer
   }

   private func checkCorner() {
      let launcher = LauncherWindowController.shared
      guard cornerSettings.0 != .none, launcher.isVisible else {
         // The app still counts as hidden for a moment after opening
         if cornerSettings.0 != .none, Date().timeIntervalSince(launcher.shownAt) < 1 { return }
         cornerTimer?.invalidate()
         cornerTimer = nil
         return
      }
      mouseMoved(flags: NSEvent.modifierFlags)
   }

   private func mouseMoved(flags: NSEvent.ModifierFlags) {
      let entered = cornerDetector.update(pointerLocation(), corner: cornerSettings.0, screens: NSScreen.screens.map(\.frame))
      guard entered, cornerSettings.1.matches(flags) else { return }
      let launcher = LauncherWindowController.shared
      // Something is being dragged inside the launcher
      if launcher.isInFront && NSEvent.pressedMouseButtons != 0 { return }
      launcher.toggle()
   }

   // MARK: - F4 key

   static var hasAccessibilityPermission: Bool { AXIsProcessTrusted() }

   static func requestAccessibilityPermission() {
      _ = AXIsProcessTrustedWithOptions(["AXTrustedCheckOptionPrompt": true] as CFDictionary)
   }

   private func updateF4Key(_ enabled: Bool) {
      if !enabled || !Self.hasAccessibilityPermission {
         if let eventTapSource { CFRunLoopRemoveSource(CFRunLoopGetMain(), eventTapSource, .commonModes) }
         if let eventTap { CFMachPortInvalidate(eventTap) }
         eventTap = nil
         eventTapSource = nil
         return
      }
      guard eventTap == nil else { return }

      let mask = CGEventMask(1 << CGEventType.keyDown.rawValue) | CGEventMask(1 << CGEventType.keyUp.rawValue)
      eventTap = CGEvent.tapCreate(tap: .cgSessionEventTap, place: .headInsertEventTap, options: .defaultTap, eventsOfInterest: mask, callback: { _, type, event, _ in
         if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
            DispatchQueue.main.async { TriggerManager.shared.enableEventTap() }
            return Unmanaged.passUnretained(event)
         }
         guard TriggerManager.isLaunchKey(event.getIntegerValueField(.keyboardEventKeycode)) else {
            return Unmanaged.passUnretained(event)
         }
         if type == .keyDown && event.getIntegerValueField(.keyboardEventAutorepeat) == 0 {
            DispatchQueue.main.async { LauncherWindowController.shared.toggle() }
         }
         return nil
      }, userInfo: nil)
      guard let eventTap else { return }
      eventTapSource = CFMachPortCreateRunLoopSource(nil, eventTap, 0)
      CFRunLoopAddSource(CFRunLoopGetMain(), eventTapSource, .commonModes)
      enableEventTap()
   }

   private func enableEventTap() {
      if let eventTap { CGEvent.tapEnable(tap: eventTap, enable: true) }
   }

   /// The special function of F4: Launchpad (131) on older keyboards, Spotlight (177) on newer ones
   nonisolated static func isLaunchKey(_ keyCode: Int64) -> Bool {
      keyCode == 131 || keyCode == 177
   }
}
