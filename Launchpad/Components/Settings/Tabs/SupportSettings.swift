import SwiftUI

struct SupportSettings: View {
   var body: some View {
      SettingsCard("Launchpad Plus") {
         link("GitHub", L10n.supportGitHub, "https://github.com/selena-chease/Launchpad-Plus")
         link("Buy Me a Coffee", L10n.supportCoffee, "https://buymeacoffee.com/waikiki.com")
      }
   }

   private func link(_ title: String, _ subtitle: String, _ url: String) -> some View {
      SettingsRow(title, subtitle: subtitle) {
         SettingsButton(L10n.open) {
            guard let url = URL(string: url) else { return }
            NSWorkspace.shared.open(url)
            // The launcher would cover the browser
            AppLauncher.exit()
         }
         .help(url)
         .accessibilityLabel("\(L10n.open): \(title)")
      }
   }
}
