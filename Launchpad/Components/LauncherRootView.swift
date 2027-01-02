import SwiftUI

struct LauncherRootView: View {
   @ObservedObject private var settingsManager = SettingsManager.shared
   @ObservedObject private var appManager = AppManager.shared
   @ObservedObject private var state = LauncherState.shared

   private var settings: LaunchpadSettings { settingsManager.settings }

   var body: some View {
      ZStack {
         EmptyArea(page: nil)

         PagedGridView(pages: appManager.pages, settings: settings, state: state)
            .padding(state.insets)
            // Otherwise typing would still go to the search field behind the settings
            .disabled(state.showSettings)
            .opacity(state.showSettings ? LaunchpadConstants.overlayOpacity : 1.0)
            .animation(LaunchpadConstants.fadeAnimation, value: state.showSettings)

         if state.showSettings {
            SettingsView(onDismiss: { state.showSettings = false }, initialTab: settings.isActivated ? .layout : .activation)
         }
      }
      .frame(maxWidth: .infinity, maxHeight: .infinity)
      .modifier(TransitionZoom())
      .background(BackgroundView(settings: settings, openings: state.openings))
      .ignoresSafeArea()
      .modifier(LauncherDialogs(state: state))
      .modifier(AccentTint())
   }
}

/// The space between the icons: click to close, right-click for page commands
struct EmptyArea: View {
   let page: Int?

   var body: some View {
      Color.clear
         .contentShape(Rectangle())
         .onTapGesture {
            let state = LauncherState.shared
            if state.didSwipe { return }
            if !state.selection.isEmpty {
               state.selection = []
            } else if SettingsManager.shared.settings.closeOnEmptyClick {
               AppLauncher.exit()
            }
         }
         .contextMenu { PageContextMenu(page: page) }
   }
}

/// Dialogs for renaming, uninstalling and errors
struct LauncherDialogs: ViewModifier {
   @ObservedObject var state: LauncherState
   @State private var newName = ""

   func body(content: Content) -> some View {
      content
         .alert(L10n.rename, isPresented: isPresented(\.renamedItem)) {
            TextField(L10n.nameField, text: $newName)
            Button(L10n.cancel, role: .cancel) {}
            Button(L10n.ok) { rename(state.renamedItem) }
         } message: {
            Text(state.renamedItem?.isFolder == true ? "" : L10n.renameMessage)
         }
         .onChange(of: state.renamedItem) { _, item in
            if let item { newName = item.name }
         }
         .alert(L10n.errorTitle, isPresented: isPresented(\.errorMessage)) {
            Button(L10n.ok) {}
         } message: {
            Text(state.errorMessage ?? "")
         }
         .sheet(item: $state.uninstallPlan) { UninstallView(plan: $0) }
   }

   private func isPresented<T>(_ keyPath: ReferenceWritableKeyPath<LauncherState, T?>) -> Binding<Bool> {
      Binding(get: { state[keyPath: keyPath] != nil }, set: { if !$0 { state[keyPath: keyPath] = nil } })
   }

   private func rename(_ item: AppGridItem?) {
      switch item {
      case .app(let app):
         AppManager.shared.renameApp(path: app.path, to: newName)
      case .folder(var folder):
         folder.name = newName.trimmingCharacters(in: .whitespacesAndNewlines)
         AppManager.shared.updateFolder(folder)
         AppManager.shared.saveAppGridItems()
      case .category, nil:
         break
      }
   }
}

struct UninstallView: View {
   let plan: UninstallPlan
   @Environment(\.dismiss) private var dismiss
   @State private var includeRelatedFiles = true

   var body: some View {
      VStack(alignment: .leading, spacing: 14) {
         HStack(spacing: 12) {
            Image(nsImage: plan.app.icon).resizable().frame(width: 48, height: 48)
            VStack(alignment: .leading, spacing: 4) {
               Text(String(format: L10n.uninstallTitle, plan.app.name)).font(.headline)
               Text(L10n.uninstallMessage).font(.subheadline).foregroundColor(.secondary)
            }
         }
         Text(plan.app.path).font(.caption).textSelection(.enabled)

         if !plan.relatedFiles.isEmpty {
            Toggle(L10n.uninstallRelated, isOn: $includeRelatedFiles)
            ScrollView {
               VStack(alignment: .leading, spacing: 4) {
                  ForEach(plan.relatedFiles, id: \.self) { file in
                     Text((file.path as NSString).abbreviatingWithTildeInPath)
                        .font(.caption)
                        .foregroundColor(includeRelatedFiles ? .primary : .secondary)
                  }
               }
               .frame(maxWidth: .infinity, alignment: .leading)
            }
            .frame(maxHeight: 140)
         }
         HStack {
            Spacer()
            Button(L10n.cancel, role: .cancel) { dismiss() }.keyboardShortcut(.cancelAction)
            Button(L10n.moveToTrash, role: .destructive) {
               dismiss()
               Uninstaller.uninstall(plan, includingRelatedFiles: includeRelatedFiles)
            }
         }
      }
      .padding(20)
      .frame(width: 440)
   }
}
