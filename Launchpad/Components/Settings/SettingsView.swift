import SwiftUI

enum SettingsTab: SettingsPage {
   case layout, features, launching, appearance, actions, hiddenApps, categories, locations, activation, support

   var symbol: String {
      switch self {
      case .layout: return "square.grid.3x3.fill"
      case .features: return "sparkles"
      case .launching: return "cursorarrow.motionlines"
      case .appearance: return "paintbrush.fill"
      case .actions: return "bolt.fill"
      case .hiddenApps: return "eye.slash.fill"
      case .categories: return "tag.fill"
      case .locations: return "folder.fill"
      case .activation: return "key.fill"
      case .support: return "heart.fill"
      }
   }

   var tint: Color {
      switch self {
      case .layout, .activation: return SettingsStyle.accent
      case .features, .categories: return SettingsStyle.teal
      case .launching, .locations: return SettingsStyle.blue
      case .appearance: return SettingsStyle.pink
      case .actions: return SettingsStyle.orange
      case .hiddenApps: return SettingsStyle.green
      case .support: return SettingsStyle.red
      }
   }

   var title: String {
      switch self {
      case .layout: return L10n.layout
      case .features: return L10n.features
      case .launching: return L10n.launching
      case .appearance: return L10n.appearance
      case .actions: return L10n.actions
      case .hiddenApps: return L10n.hiddenApps
      case .categories: return L10n.categories
      case .locations: return L10n.locations
      case .activation: return L10n.activation
      case .support: return L10n.support
      }
   }
}

struct SettingsView: View {
   private let settingsManager = SettingsManager.shared
   let onDismiss: () -> Void

   @State private var selectedTab: SettingsTab
   @State private var settings: LaunchpadSettings = SettingsManager.shared.settings
   @State private var showResetConfirmation = false

   init(onDismiss: @escaping () -> Void, initialTab: SettingsTab = .layout) {
      self.onDismiss = onDismiss
      _selectedTab = State(initialValue: initialTab)
   }

   var body: some View {
      ZStack {
         Color.black.opacity(0.4)
            .ignoresSafeArea()
            .onTapGesture(perform: onDismiss)

         SettingsShell(
            appName: "Launchpad Plus",
            subtitle: L10n.settingsTitle,
            icon: settings.appIcon.image(px: 128) ?? NSApp.applicationIconImage,
            selection: $selectedTab,
            isEnabled: { $0 == .activation || $0 == .support || settings.isActivated },
            close: (L10n.cancel, onDismiss),
            footer: AnyView(footer)
         ) { tab in
            switch tab {
            case .layout: LayoutSettings(settings: $settings)
            case .features: FeaturesSettings(settings: $settings)
            case .launching: LaunchSettings(settings: $settings)
            case .appearance: AppearanceSettings(settings: $settings)
            case .actions: ActionsSettings()
            case .hiddenApps: HiddenAppsSettings()
            case .categories: CategorySettings()
            case .locations: LocationsSettings(settings: $settings)
            case .activation: ActivationSettings(settings: $settings)
            case .support: SupportSettings()
            }
         }
         .frame(maxWidth: 800, maxHeight: 560)
         .clipShape(RoundedRectangle(cornerRadius: 16))
         .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(SettingsStyle.stroke))
         .background(
            RoundedRectangle(cornerRadius: 16)
               .fill(SettingsStyle.window)
               .shadow(color: .black.opacity(0.3), radius: 20, x: 0, y: 10)
         )
      }
      // Shows the color while choosing it. Without Apply the saved one comes back.
      .onChange(of: settings.accentColor) { _, color in AccentColor.shared.custom = AccentColor.hex(from: color) }
      .onDisappear { AccentColor.shared.custom = AccentColor.hex(from: settingsManager.settings.accentColor) }
      .alert(L10n.resetToDefaults, isPresented: $showResetConfirmation) {
         Button(L10n.cancel, role: .cancel) {}
         Button(L10n.resetToDefaults, role: .destructive, action: reset)
      } message: {
         Text(L10n.resetMessage)
      }
   }

   /// The launcher is behind the settings, so they only change when they are applied.
   private var footer: some View {
      HStack(spacing: 10) {
         SettingsButton(L10n.resetToDefaults) { showResetConfirmation = true }
         Spacer()
         SettingsButton(L10n.cancel, action: onDismiss)
         Button(L10n.apply, action: apply).buttonStyle(.borderedProminent)
      }
   }

   private func apply() {
      // A number that is still being typed only counts once its field loses the focus
      NSApp.keyWindow?.makeFirstResponder(nil)
      DispatchQueue.main.async {
         settings = Self.save(settings, replacing: settingsManager.settings)
         onDismiss()
      }
   }

   private func reset() {
      let old = settingsManager.settings
      settings = Self.save(settingsManager.resetToDefaults(), replacing: old)
   }

   /// Saves the settings and updates everything that depends on what changed. Returns what was really saved.
   static func save(_ newSettings: LaunchpadSettings, replacing old: LaunchpadSettings) -> LaunchpadSettings {
      let settingsManager = SettingsManager.shared, appManager = AppManager.shared
      var settings = newSettings
      // Changed outside of this window while it was open
      settings.sortOrder = old.sortOrder
      settingsManager.saveSettings(newSettings: settings)
      settings = settingsManager.settings

      if settings.startAtLogin != old.startAtLogin {
         let succeeded = settings.startAtLogin ? LoginItemManager.shared.enableLoginItem() : LoginItemManager.shared.disableLoginItem()
         if !succeeded && settings.startAtLogin {
            settings.startAtLogin = false
            settingsManager.saveSettings(newSettings: settings)
            LauncherState.shared.errorMessage = L10n.loginItemFailed
         }
      }

      let needsIcons = IconCacheManager.shared.setIconSize(settings.iconSize)
      if needsIcons || old.customAppLocations != settings.customAppLocations {
         appManager.loadAppGridItems(appsPerPage: settings.appsPerPage)
      } else if old.appsPerPage != settings.appsPerPage {
         appManager.recalculatePages(appsPerPage: settings.appsPerPage)
         appManager.saveAppGridItems()
      }
      LauncherState.shared.currentPage = min(LauncherState.shared.currentPage, appManager.pages.count)
      AppDelegate.applySettings()
      return settings
   }
}
