import SwiftUI

struct HotKeyRecorder: View {
   @Binding var hotKey: HotKey?
   @State private var monitor: Any?

   var body: some View {
      HStack {
         Text(L10n.hotKey)
            .font(.headline)
         Spacer()
         Button(monitor != nil ? L10n.pressHotKey : hotKey?.displayName ?? L10n.recordHotKey) {
            monitor == nil ? start() : stop()
         }
         if hotKey != nil && monitor == nil {
            Button { hotKey = nil } label: { Image(systemName: "xmark.circle.fill") }
               .buttonStyle(.plain)
               .foregroundColor(.secondary)
         }
      }
      .onDisappear(perform: stop)
      // Otherwise the shortcut would stay switched off while the launcher is closed
      .onReceive(NotificationCenter.default.publisher(for: NSApplication.didResignActiveNotification)) { _ in stop() }
   }

   private func start() {
      LauncherState.shared.isRecordingHotKey = true
      TriggerManager.shared.suspendHotKey()
      monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
         if event.keyCode == KeyCodeConstants.escape {
            stop()
         } else if let recorded = HotKey(keyCode: event.keyCode, flags: event.modifierFlags, characters: event.charactersIgnoringModifiers) {
            hotKey = recorded
            stop()
         }
         return nil
      }
   }

   private func stop() {
      guard let monitor else { return }
      NSEvent.removeMonitor(monitor)
      self.monitor = nil
      LauncherState.shared.isRecordingHotKey = false
      TriggerManager.shared.apply(SettingsManager.shared.settings)
   }
}
