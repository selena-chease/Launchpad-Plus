import SwiftUI
import AppKit

struct BackgroundView: View {
   let settings: LaunchpadSettings
   /// Changes when the launcher opens, to pick up a new wallpaper
   let openings: Int

   var body: some View {
      Group {
         switch settings.backgroundType {
         case .default:
            WindowBackground()
         case .wallpaper:
            PictureBackground(url: wallpaper, blur: settings.backgroundBlur)
         case .custom:
            PictureBackground(url: settings.customBackgroundPath.isEmpty ? nil : URL(fileURLWithPath: settings.customBackgroundPath), blur: settings.backgroundBlur)
         }
      }
      .ignoresSafeArea()
   }

   private var wallpaper: URL? {
      (settings.launchScreen.screen ?? NSScreen.main).flatMap { NSWorkspace.shared.desktopImageURL(for: $0) }
   }
}
