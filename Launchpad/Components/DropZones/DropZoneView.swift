import SwiftUI

/// Turns the page while something is dragged to the left or right edge
struct DropZoneView: View {
   let isLeading: Bool
   let isEnabled: Bool
   let transparency: Double
   let onNavigate: () -> Void

   @State private var isTargeted = false
   @State private var timer: Task<Void, Never>?

   var body: some View {
      Rectangle()
         .fill(isTargeted && isEnabled ? SettingsStyle.accent.opacity(0.2 * transparency) : Color.clear)
         .frame(width: LaunchpadConstants.dropZoneWidth)
         .overlay {
            if isTargeted && isEnabled {
               Image(systemName: isLeading ? "chevron.left" : "chevron.right")
                  .font(.system(size: 20, weight: .medium))
                  .foregroundColor(SettingsStyle.accent)
            }
         }
         .onDrop(of: GridDrop.types, isTargeted: $isTargeted) { _ in
            LauncherState.shared.endDrag()
            return false
         }
         .onChange(of: isTargeted) { _, targeted in
            timer?.cancel()
            guard targeted, isEnabled else { return }
            timer = Task { @MainActor in
               // Keeps turning pages while the pointer stays at the edge
               while !Task.isCancelled {
                  try? await Task.sleep(for: .seconds(LaunchpadConstants.hoverDelay))
                  if Task.isCancelled { return }
                  onNavigate()
               }
            }
         }
         .onDisappear { timer?.cancel() }
   }
}
