import SwiftUI

struct ActivationSettings: View {
   @Binding var settings: LaunchpadSettings
   
   @State private var enteredProductKey: String = ""
   @State private var showValidationMessage = false
   @State private var validationMessage = ""
   @State private var isValid = false
   
   var body: some View {
      SettingsCard(L10n.productKey) {
         SettingsRow(L10n.activationStatus) {
            Label(settings.isActivated ? L10n.activated : L10n.notActivated,
                  systemImage: settings.isActivated ? "checkmark.circle.fill" : "xmark.circle.fill")
               .font(.system(size: 12, weight: .medium))
               .foregroundStyle(settings.isActivated ? SettingsStyle.greenText : SettingsStyle.orangeText)
         }
         VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
               TextField(L10n.enterProductKey, text: $enteredProductKey)
                  .textFieldStyle(.roundedBorder)
                  .font(.system(.body, design: .monospaced))
                  .onSubmit(validateAndActivate)
                  .onChange(of: enteredProductKey) { _, _ in
                     showValidationMessage = false
                  }
               SettingsButton(L10n.activate, action: validateAndActivate)
            }
            if showValidationMessage {
               Text(validationMessage)
                  .font(.system(size: 11))
                  .foregroundStyle(isValid ? SettingsStyle.greenText : SettingsStyle.redText)
            }
         }
         SettingsRow(L10n.purchaseLicense, subtitle: L10n.purchasePrompt) {
            SettingsButton(L10n.open, action: openPurchaseLink)
         }
      }
   }

   private func validateAndActivate() {
      let key = enteredProductKey.trimmingCharacters(in: .whitespacesAndNewlines)
      
      // A valid key is saved right away, and a wrong one never replaces it
      if LaunchpadKeys.isActivated(key: key) {
         settings.productKey = key
         var saved = SettingsManager.shared.settings
         saved.productKey = key
         SettingsManager.shared.saveSettings(newSettings: saved)
         isValid = true
         validationMessage = L10n.activationSuccessful
         showValidationMessage = true
      } else {
         isValid = false
         validationMessage = L10n.invalidProductKey
         showValidationMessage = true
      }
   }
   
   private func openPurchaseLink() {
      NSWorkspace.shared.open(URL(string: "https://buymeacoffee.com/waikiki.com/")!);
      AppLauncher.exit();
   }
}
