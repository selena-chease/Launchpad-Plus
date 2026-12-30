import SwiftUI

struct SearchBarView: View {
   @Binding var searchText: String
   let sortOrder: SortOrder
   var onSortChange: ((SortOrder) -> Void)?
   var onSettingsOpen: (() -> Void)?
   var transparency: Double
   var showIcons: Bool

   @State private var showSortMenu = false
   @State private var hoveredItem: SortOrder?
   @FocusState private var isFocused: Bool

   var body: some View {
      HStack(spacing: 12) {
         Spacer()

         // Sort button
         if showIcons {
            Button(action: { showSortMenu.toggle() }) {
               Image(systemName: "arrow.up.arrow.down")
                  .font(.system(size: 16, weight: .medium))
                  .foregroundColor(.primary)
                  .frame(width: 36, height: 36)
                  .contentShape(Circle())
                  .glassPanel(cornerRadius: 18, transparency: transparency)
            }
            .buttonStyle(.plain)
            .popover(isPresented: $showSortMenu, arrowEdge: .bottom) {
               VStack(alignment: .leading, spacing: 0) {
                  ForEach(SortOrder.allCases, id: \.self) { order in
                     Button(action: {
                        onSortChange?(order)
                        showSortMenu = false
                     }) {
                        HStack(spacing: 12) {
                           Text(order.displayName)
                              .font(.system(size: 14))
                              .foregroundColor(.primary)
                           Spacer()
                           if sortOrder == order {
                              Image(systemName: "checkmark")
                                 .font(.system(size: 13, weight: .semibold))
                                 .foregroundColor(.blue)
                           }
                        }
                        .contentShape(Rectangle())
                        .padding(.horizontal, 16)
                        .padding(.vertical, 10)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Rectangle().fill(hoveredItem == order ? Color.primary.opacity(0.06) : Color.clear))
                     }
                     .buttonStyle(SortMenuItemButtonStyle())
                     .onHover { hovering in
                        withAnimation(.easeInOut(duration: 0.12)) {
                           hoveredItem = hovering ? order : nil
                        }
                     }
                  }
               }
               .padding(.vertical, 4)
               .frame(minWidth: 200)
            }
         }

         // Search bar
         HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
               .foregroundColor(.secondary)
               .font(.system(size: 14))

            TextField(L10n.searchPlaceholder, text: $searchText)
               .textFieldStyle(.plain)
               .font(.system(size: 16, weight: .regular))
               .focused($isFocused)
               .tint(.gray)

            if !searchText.isEmpty {
               Button(action: {
                  searchText = "";
                  isFocused = true
               }) {
                  Image(systemName: "xmark.circle.fill")
                     .foregroundColor(.secondary)
                     .font(.system(size: 14))
               }
               .buttonStyle(.plain)
            }
         }
         .padding(.horizontal, 12)
         .padding(.vertical, 6)
         .frame(width: LaunchpadConstants.searchBarWidth, height: LaunchpadConstants.searchBarHeight)
         .glassPanel(cornerRadius: 18, transparency: transparency)

         // Settings button
         if showIcons {
            Button(action: { onSettingsOpen?() }) {
               Image(systemName: "gearshape.fill")
                  .font(.system(size: 16, weight: .medium))
                  .foregroundColor(.primary)
                  .frame(width: 36, height: 36)
                  .contentShape(Circle())
                  .glassPanel(cornerRadius: 18, transparency: transparency)
            }
            .buttonStyle(.plain)
         }
         Spacer()
      }
      .padding(.top, 20)
      .padding(.bottom, 8)
      .onAppear { isFocused = true }
      // Typing always goes to the search field, also after renaming or closing a dialog
      .onReceive(LauncherState.shared.$openings) { _ in focus() }
      .onReceive(LauncherState.shared.$openFolderId) { _ in focus() }
      .onReceive(LauncherState.shared.$selectedCategory) { _ in focus() }
      .onReceive(LauncherState.shared.focusSearch) { focus() }
      .onReceive(LauncherState.shared.$showSettings) { if !$0 { focus() } }
   }

   private func focus() {
      DispatchQueue.main.async { isFocused = true }
   }
}
