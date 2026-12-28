import AppKit
import os

/// Recognizes when the fingers on the trackpad move together
struct PinchDetector {
   private var startSpread: Double?
   private var fired = false

   /// Takes the normalized finger positions of one frame; returns true once per completed pinch
   mutating func update(_ points: [CGPoint]) -> Bool {
      guard points.count >= 4 else {
         if points.isEmpty { fired = false }
         startSpread = nil
         return false
      }
      let count = Double(points.count)
      let center = CGPoint(x: points.map(\.x).reduce(0, +) / count, y: points.map(\.y).reduce(0, +) / count)
      let spread = points.map { hypot($0.x - center.x, $0.y - center.y) }.reduce(0, +) / count
      let start = max(startSpread ?? spread, spread)
      startSpread = start
      guard !fired, start > 0.12, spread < start * 0.6 else { return false }
      fired = true
      return true
   }
}

/// macOS has no public API for system-wide trackpad gestures, so this reads the touches from the private
/// MultitouchSupport framework. If that is missing or changes, the gesture just does nothing.
@MainActor
final class PinchGestureMonitor {
   static let shared = PinchGestureMonitor()

   private typealias Callback = @convention(c) (UnsafeRawPointer?, UnsafeRawPointer?, Int32, Double, Int32) -> Int32
   private typealias CreateList = @convention(c) () -> Unmanaged<CFArray>?
   private typealias Register = @convention(c) (UnsafeRawPointer, Callback) -> Void
   private typealias Start = @convention(c) (UnsafeRawPointer, Int32) -> Int32
   private typealias Stop = @convention(c) (UnsafeRawPointer) -> Int32

   private nonisolated static let detector = OSAllocatedUnfairLock(initialState: PinchDetector())
   private var devices: CFArray?
   private var wakeObserver: NSObjectProtocol?

   private nonisolated static func function<T>(_ name: String, as type: T.Type) -> T? {
      guard let library = dlopen("/System/Library/PrivateFrameworks/MultitouchSupport.framework/MultitouchSupport", RTLD_LAZY),
            let symbol = dlsym(library, name) else { return nil }
      return unsafeBitCast(symbol, to: type)
   }

   var deviceCount: Int { devices.map(CFArrayGetCount) ?? 0 }

   func setEnabled(_ enabled: Bool) {
      guard enabled != (devices != nil) else { return }
      enabled ? start() : stop()
   }

   private func start() {
      guard let createList = Self.function("MTDeviceCreateList", as: CreateList.self),
            let register = Self.function("MTRegisterContactFrameCallback", as: Register.self),
            let start = Self.function("MTDeviceStart", as: Start.self),
            let list = createList()?.takeRetainedValue() else { return }
      devices = list
      forEachDevice { device in
         register(device, Self.callback)
         _ = start(device, 0)
      }
      // Touches stop arriving after sleep until the devices are opened again
      if wakeObserver == nil {
         wakeObserver = NSWorkspace.shared.notificationCenter.addObserver(forName: NSWorkspace.didWakeNotification, object: nil, queue: .main) { _ in
            MainActor.assumeIsolated {
               guard PinchGestureMonitor.shared.devices != nil else { return }
               PinchGestureMonitor.shared.stop()
               PinchGestureMonitor.shared.start()
            }
         }
      }
   }

   private func stop() {
      if let unregister = Self.function("MTUnregisterContactFrameCallback", as: Register.self),
         let stop = Self.function("MTDeviceStop", as: Stop.self) {
         forEachDevice { device in
            unregister(device, Self.callback)
            _ = stop(device)
         }
      }
      devices = nil
   }

   private func forEachDevice(_ action: (UnsafeRawPointer) -> Void) {
      guard let devices else { return }
      for index in 0..<CFArrayGetCount(devices) {
         if let device = CFArrayGetValueAtIndex(devices, index) { action(device) }
      }
   }

   /// Layout of one touch: 96 bytes, state at 20 (4 = touching), normalized x and y at 32 and 36
   private nonisolated static let callback: Callback = { _, touches, count, _, _ in
      var points: [CGPoint] = []
      if let touches, count > 0, count <= 16 {
         for index in 0..<Int(count) {
            let touch = touches + index * 96
            guard touch.load(fromByteOffset: 20, as: Int32.self) == 4 else { continue }
            let x = touch.load(fromByteOffset: 32, as: Float.self), y = touch.load(fromByteOffset: 36, as: Float.self)
            guard (0...1).contains(x), (0...1).contains(y) else { continue }
            points.append(CGPoint(x: CGFloat(x), y: CGFloat(y)))
         }
      }
      let positions = points
      if detector.withLock({ $0.update(positions) }) {
         DispatchQueue.main.async {
            if !LauncherWindowController.shared.isVisible { LauncherWindowController.shared.show() }
         }
      }
      return 0
   }
}
