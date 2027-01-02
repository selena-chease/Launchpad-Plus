import SwiftUI

struct HiddenAppsSettings: View {
   private let appManager = AppManager.shared
   private let settingsManager = SettingsManager.shared

   @State private var hiddenApps: [AppInfo] = []
   @State private var showingUnhideAllConfirmation = false

   var body: some View {
      Group {
         SettingsCard(L10n.hiddenApps) {
            if hiddenApps.isEmpty {
               Text(L10n.noHiddenApps)
                  .font(.system(size: 13))
                  .foregroundStyle(SettingsStyle.secondary)
            }
            ForEach(hiddenApps) { app in
               HiddenAppRow(app: app) { unhideApp(app) }
            }
            if !hiddenApps.isEmpty {
               HStack {
                  Spacer()
                  SettingsButton(L10n.unhideAllApps) { showingUnhideAllConfirmation = true }
               }
            }
         }
         SettingsFootnote(L10n.hiddenAppsDescription)
      }
      .onAppear(perform: refreshHiddenApps)
      .alert(L10n.unhideAllApps, isPresented: $showingUnhideAllConfirmation) {
         Button(L10n.cancel, role: .cancel) { }
         Button(L10n.unhideAllApps, role: .destructive) {
            unhideAllApps()
         }
      } message: {
         Text(L10n.unhideAllMessage)
      }
   }

   private func refreshHiddenApps() {
      hiddenApps = appManager.getHiddenApps()
   }

   private func unhideApp(_ app: AppInfo) {
      appManager.unhideApp(path: app.path, appsPerPage: settingsManager.settings.appsPerPage)
      refreshHiddenApps()
   }

   private func unhideAllApps() {
      appManager.unhideApps(paths: Set(hiddenApps.map(\.path)), appsPerPage: settingsManager.settings.appsPerPage)
      refreshHiddenApps()
   }
}

struct HiddenAppRow: View {
   let app: AppInfo
   let onUnhide: () -> Void

   var body: some View {
      HStack(spacing: 9) {
         Image(nsImage: app.icon)
            .resizable()
            .frame(width: 24, height: 24)
         Text(app.name)
            .font(.system(size: 13, weight: .medium))
            .foregroundStyle(SettingsStyle.text)
         Spacer()
         SettingsIconButton(L10n.unhideApp, symbol: "eye", action: onUnhide)
      }
   }
}
