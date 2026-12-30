import AppKit
import Foundation

@MainActor
final class IconCacheManager {
   static let shared = IconCacheManager()

   private var cache: [String: NSImage] = [:]

   /// Pixels per icon: enough for a hovered icon on a Retina display, and no more
   private(set) var pixelSize: CGFloat = LaunchpadConstants.iconDisplaySize

   /// Returns whether cached icons were dropped because the new size needs a different resolution
   func setIconSize(_ iconSize: Double) -> Bool {
      let needed = max((iconSize * 2 * LaunchpadConstants.hoveredItemScale / 32).rounded(.up) * 32, 128)
      guard needed != pixelSize else { return false }
      pixelSize = needed
      cache.removeAll()
      return true
   }

   func icon(forPath path: String) -> NSImage {
      if let cachedIcon = cache[path] {
         return cachedIcon
      }

      // Safari is a link to the system volume; the icon of a link has an arrow on it
      let target = (path as NSString).resolvingSymlinksInPath
      let icon = NSWorkspace.shared.icon(forFile: target).flattenedForConsistency(targetPixelSize: pixelSize)
      cache[path] = icon
      return icon
   }

   func removeIcon(forPath path: String) {
      cache.removeValue(forKey: path)
   }

   func clearCache() {
      cache.removeAll()
   }
}
