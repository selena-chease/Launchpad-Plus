import SwiftUI

enum SettingsTab: CaseIterable {
   case layout, features, launching, background, actions, hiddenApps, categories, locations, activation

   var icon: String {
      switch self {
      case .layout: return "square.grid.3x3"
      case .features: return "sparkles"
      case .launching: return "cursorarrow.motionlines"
      case .background: return "photo"
      case .actions: return "bolt"
      case .hiddenApps: return "eye.slash"
      case .categories: return "tag.fill"
      case .locations: return "folder"
      case .activation: return "key.fill"
      }
   }

   var title: String {
      switch self {
      case .layout: return L10n.layout
      case .features: return L10n.features
      case .launching: return L10n.launching
      case .background: return L10n.background
      case .actions: return L10n.actions
      case .hiddenApps: return L10n.hiddenApps
      case .categories: return L10n.categories
      case .locations: return L10n.locations
      case .activation: return L10n.activation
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

         VStack(spacing: 0) {
            HStack {
               Text(L10n.launchpadSettings)
                  .font(.title2)
                  .fontWeight(.semibold)
               Spacer()
               Button("✕", action: onDismiss)
                  .buttonStyle(.plain)
                  .foregroundColor(.secondary)
                  .font(.title3)
            }
            .padding(.bottom, 16)

            HStack(spacing: 0) {
               // Sidebar with vertical tabs
               VStack(alignment: .leading, spacing: 4) {
                  ForEach(SettingsTab.allCases, id: \.self) { tab in
                     SidebarTabButton(
                        icon: tab.icon,
                        label: tab.title,
                        isSelected: selectedTab == tab,
                        action: { selectedTab = tab },
                        isDisabled: tab != .activation && !settings.isActivated
                     )
                  }
                  Spacer()
               }
               .frame(width: 200)
               .padding(.trailing, 16)

               Divider()
                  .padding(.trailing, 16)

               // Content area
               VStack {
                  ScrollView(.vertical) {
                     Group {
                        switch selectedTab {
                        case .layout: LayoutSettings(settings: $settings)
                        case .features: FeaturesSettings(settings: $settings)
                        case .launching: LaunchSettings(settings: $settings)
                        case .background: BackgroundSettings(settings: $settings)
                        case .actions: ActionsSettings()
                        case .hiddenApps: HiddenAppsSettings()
                        case .categories: CategorySettings()
                        case .locations: LocationsSettings(settings: $settings)
                        case .activation: ActivationSettings(settings: $settings)
                        }
                     }
                     .frame(maxWidth: .infinity, alignment: .topLeading)
                     .padding(.trailing, 12)
                     .padding(.bottom, 12)
                  }
                  .scrollBounceBehavior(.basedOnSize)

                  HStack(spacing: 16) {
                     Button(L10n.resetToDefaults) { showResetConfirmation = true }.buttonStyle(.bordered)
                     Spacer()
                     Button(L10n.cancel, action: onDismiss).buttonStyle(.bordered)
                     Button(L10n.apply, action: apply).buttonStyle(.borderedProminent)
                  }
               }
            }
         }
         .padding(24)
         .frame(maxWidth: 780, maxHeight: 560)
         .background(
            RoundedRectangle(cornerRadius: 16)
               .fill(.regularMaterial)
               .shadow(color: .black.opacity(0.3), radius: 20, x: 0, y: 10)
         )
         .overlay(
            RoundedRectangle(cornerRadius: 16).stroke(.white.opacity(0.2), lineWidth: 1)
         )
      }
      .alert(L10n.resetToDefaults, isPresented: $showResetConfirmation) {
         Button(L10n.cancel, role: .cancel) {}
         Button(L10n.resetToDefaults, role: .destructive, action: reset)
      } message: {
         Text(L10n.resetMessage)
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
