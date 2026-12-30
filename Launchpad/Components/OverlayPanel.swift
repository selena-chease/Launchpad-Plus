import SwiftUI

/// The panel of an open folder or category, just large enough for its apps
struct OverlayPanel<Header: View, Content: View>: View {
   let count: Int
   let columns: Int
   let settings: LaunchpadSettings
   /// The app selected with the keyboard, which is kept in view
   let selectedId: UUID?
   @ViewBuilder let header: () -> Header
   @ViewBuilder let content: (LayoutMetrics) -> Content
   private var dropDelegate: FolderDropDelegate?

   init(count: Int, columns: Int, settings: LaunchpadSettings, selectedId: UUID? = nil,
        @ViewBuilder header: @escaping () -> Header, @ViewBuilder content: @escaping (LayoutMetrics) -> Content) {
      self.count = count
      self.columns = columns
      self.settings = settings
      self.selectedId = selectedId
      self.header = header
      self.content = content
   }

   func panelDrop(_ delegate: FolderDropDelegate) -> Self {
      var panel = self
      panel.dropDelegate = delegate
      return panel
   }

   private let padding: CGFloat = 28
   private let headerHeight: CGFloat = 60

   var body: some View {
      GeometryReader { geo in
         let available = CGSize(width: geo.size.width * 0.9, height: geo.size.height * 0.85)
         let cell = min(settings.iconSize * 1.5, (available.width - padding * 2) / CGFloat(columns))
         let layout = LayoutMetrics(cellWidth: cell, iconSize: settings.iconSize, showLabels: settings.showLabels)
         let rows = max(1, min(settings.folderRows, (count + columns - 1) / columns))
         let height = min(CGFloat(rows) * layout.cellHeight + headerHeight + padding, available.height)

         VStack(spacing: 0) {
            header().frame(height: headerHeight)
            ScrollViewReader { proxy in
               ScrollView(.vertical, showsIndicators: false) {
                  LazyVGrid(columns: GridLayoutUtility.createGridColumns(count: columns, cellWidth: layout.cellWidth, spacing: 0), spacing: 0) {
                     content(layout)
                  }
               }
               .scrollBounceBehavior(.basedOnSize)
               .onChange(of: selectedId) { _, id in
                  guard let id else { return }
                  withAnimation(LaunchpadConstants.easeInOutAnimation) { proxy.scrollTo(id) }
               }
            }
         }
         .padding(.horizontal, padding)
         .padding(.bottom, padding)
         .frame(width: layout.cellWidth * CGFloat(columns) + padding * 2, height: height)
         .contentShape(Rectangle())
         .onTapGesture {} // only clicks next to the panel close it
         .modifier(PanelDrop(delegate: dropDelegate))
         .glassPanel(cornerRadius: 28, transparency: settings.transparency)
         .position(x: geo.size.width / 2, y: geo.size.height / 2)
      }
   }
}

private struct PanelDrop: ViewModifier {
   let delegate: FolderDropDelegate?

   func body(content: Content) -> some View {
      if let delegate {
         content.onDrop(of: GridDrop.types, delegate: delegate)
      } else {
         content
      }
   }
}

/// A title that turns into a text field when clicked
struct EditableName: View {
   let name: String
   let placeholder: String
   let onCommit: (String) -> Void

   @State private var isEditing = false
   @State private var text = ""
   @FocusState private var isFocused: Bool

   var body: some View {
      Group {
         if isEditing {
            TextField(placeholder, text: $text)
               .textFieldStyle(.plain)
               .multilineTextAlignment(.center)
               .padding(.horizontal, 12)
               .padding(.vertical, 6)
               .frame(maxWidth: 320)
               .background(RoundedRectangle(cornerRadius: 8).fill(Color.primary.opacity(0.08)))
               .focused($isFocused)
               .onAppear { DispatchQueue.main.async { isFocused = true } }
               .onSubmit(finish)
               .onChange(of: isFocused) { _, focused in if !focused { finish() } }
               .onDisappear(perform: finish)
         } else {
            Text(name.isEmpty ? placeholder : name)
               .lineLimit(1)
               .contentShape(Rectangle())
               .onTapGesture {
                  text = name
                  isEditing = true
                  LauncherState.shared.isEditingName = true
                  LauncherState.shared.isNameEditCancelled = false
               }
         }
      }
      .font(.title2.weight(.medium))
   }

   private func finish() {
      guard isEditing else { return }
      let state = LauncherState.shared
      let isCancelled = state.isNameEditCancelled
      isEditing = false
      state.isEditingName = false
      state.isNameEditCancelled = false
      let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
      if !isCancelled && trimmed != name { onCommit(trimmed) }
      state.focusSearch.send()
   }
}
