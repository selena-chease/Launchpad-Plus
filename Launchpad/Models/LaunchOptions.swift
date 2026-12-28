import AppKit
import Carbon.HIToolbox

enum LayoutMode: String, Codable, CaseIterable {
   case paged, scroll
}

enum LaunchScreen: String, Codable, CaseIterable {
   case mouse, main, dock

   @MainActor var screen: NSScreen? {
      switch self {
      case .mouse:
         return NSScreen.screens.first { NSMouseInRect(NSEvent.mouseLocation, $0.frame, false) } ?? NSScreen.screens.first
      case .main:
         return NSScreen.screens.first
      case .dock:
         return NSScreen.screens.first {
            $0.visibleFrame.minY > $0.frame.minY || $0.visibleFrame.minX > $0.frame.minX || $0.visibleFrame.maxX < $0.frame.maxX
         } ?? NSScreen.screens.first
      }
   }
}

enum HotCorner: String, Codable, CaseIterable {
   case none, topLeft, topRight, bottomLeft, bottomRight

   func contains(_ point: CGPoint, in frame: CGRect, tolerance: CGFloat = 2) -> Bool {
      let left = point.x <= frame.minX + tolerance, right = point.x >= frame.maxX - tolerance
      let bottom = point.y <= frame.minY + tolerance, top = point.y >= frame.maxY - tolerance
      switch self {
      case .none: return false
      case .topLeft: return top && left
      case .topRight: return top && right
      case .bottomLeft: return bottom && left
      case .bottomRight: return bottom && right
      }
   }

   /// Whether macOS already has an action on this corner
   var conflictsWithSystem: Bool {
      let keys: [HotCorner: String] = [.topLeft: "tl", .topRight: "tr", .bottomLeft: "bl", .bottomRight: "br"]
      guard let key = keys[self] else { return false }
      let action = CFPreferencesCopyAppValue("wvous-\(key)-corner" as CFString, "com.apple.dock" as CFString) as? Int ?? 0
      return action > 1
   }
}

enum CornerModifier: String, Codable, CaseIterable {
   case none, command, option, control, shift

   func matches(_ flags: NSEvent.ModifierFlags) -> Bool {
      switch self {
      case .none: return true
      case .command: return flags.contains(.command)
      case .option: return flags.contains(.option)
      case .control: return flags.contains(.control)
      case .shift: return flags.contains(.shift)
      }
   }
}

enum DockMenuContent: String, Codable, CaseIterable {
   case none, recent, all
}

enum ReorganizeRule: String, CaseIterable {
   case name, appleFirst, dateAdded, usage, color, fillGaps
}

struct HotKey: Codable, Equatable {
   var keyCode: UInt32
   /// Raw value of `NSEvent.ModifierFlags`
   var modifiers: UInt
   var label: String

   private static let relevant: NSEvent.ModifierFlags = [.command, .option, .control, .shift]

   private static let functionKeys: [Int: String] = [
      kVK_F1: "F1", kVK_F2: "F2", kVK_F3: "F3", kVK_F4: "F4", kVK_F5: "F5", kVK_F6: "F6", kVK_F7: "F7", kVK_F8: "F8",
      kVK_F9: "F9", kVK_F10: "F10", kVK_F11: "F11", kVK_F12: "F12", kVK_F13: "F13", kVK_F14: "F14", kVK_F15: "F15",
      kVK_F16: "F16", kVK_F17: "F17", kVK_F18: "F18", kVK_F19: "F19", kVK_F20: "F20"
   ]

   private static let namedKeys: [Int: String] = [
      kVK_Space: "Space", kVK_Return: "↩", kVK_Tab: "⇥", kVK_Delete: "⌫",
      kVK_LeftArrow: "←", kVK_RightArrow: "→", kVK_UpArrow: "↑", kVK_DownArrow: "↓"
   ]

   init(keyCode: UInt32, modifiers: UInt, label: String) {
      self.keyCode = keyCode
      self.modifiers = modifiers
      self.label = label
   }

   /// Function keys work alone; every other key needs ⌘, ⌥ or ⌃ so that normal typing is never captured
   init?(keyCode: UInt16, flags: NSEvent.ModifierFlags, characters: String?) {
      let flags = flags.intersection(Self.relevant)
      let code = Int(keyCode)
      let functionKey = Self.functionKeys[code]
      guard functionKey != nil || !flags.isDisjoint(with: [.command, .option, .control]) else { return nil }
      guard let label = functionKey ?? Self.namedKeys[code] ?? characters?.uppercased(), !label.isEmpty else { return nil }
      self.init(keyCode: UInt32(keyCode), modifiers: flags.rawValue, label: label)
   }

   var flags: NSEvent.ModifierFlags { NSEvent.ModifierFlags(rawValue: modifiers) }

   var carbonModifiers: UInt32 {
      var result = 0
      if flags.contains(.command) { result |= cmdKey }
      if flags.contains(.option) { result |= optionKey }
      if flags.contains(.control) { result |= controlKey }
      if flags.contains(.shift) { result |= shiftKey }
      return UInt32(result)
   }

   var displayName: String {
      (flags.contains(.control) ? "⌃" : "") + (flags.contains(.option) ? "⌥" : "")
         + (flags.contains(.shift) ? "⇧" : "") + (flags.contains(.command) ? "⌘" : "") + label
   }
}
