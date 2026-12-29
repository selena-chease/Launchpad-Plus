import AppKit
import os

enum TrackpadGesture {
   case pinch, spread
}

/// Follows how far the fingers on the trackpad move together or apart
struct PinchDetector {
   enum Event: Equatable {
      /// 0 when the movement is recognized, 1 when it is complete; goes back if the fingers do
      case changed(TrackpadGesture, Double)
      /// The fingers were lifted, either far or fast enough or not
      case ended(TrackpadGesture, completed: Bool)
   }

   /// Size and position of the hand
   private struct Hand {
      var size: Double
      var center: CGPoint
   }

   private var last: Hand?
   private var widest = Hand(size: 0, center: .zero)
   private var narrowest = Hand(size: 0, center: .zero)
   private var fingerCount = 0
   private var lastTime = 0.0
   private var gesture: TrackpadGesture?
   private var progress = 0.0
   private var speed = 0.0
   private var waitsForLift = false

   /// Takes the normalized finger positions of one frame and its time in seconds
   mutating func update(_ points: [CGPoint], time: Double) -> Event? {
      if points.count <= 1 { waitsForLift = false }
      // Fingers leave the trackpad one by one, so a running gesture continues with three
      guard points.count >= (gesture == nil ? 4 : 3) else {
         last = nil
         fingerCount = 0
         guard let ended = gesture else { return nil }
         gesture = nil
         waitsForLift = points.count > 1
         return .ended(ended, completed: progress + speed * 0.15 > 0.5)
      }
      guard !waitsForLift else { return nil }

      let hand = Self.measure(points)
      if let last, points.count != fingerCount {
         // Another finger changes the size of the hand without any movement
         let factor = hand.size / max(last.size, 0.001)
         let dx = hand.center.x - last.center.x, dy = hand.center.y - last.center.y
         for path in [\PinchDetector.widest, \PinchDetector.narrowest] {
            self[keyPath: path].size *= factor
            self[keyPath: path].center.x += dx
            self[keyPath: path].center.y += dy
         }
      } else if last == nil {
         widest = hand
         narrowest = hand
      }
      last = hand
      fingerCount = points.count
      defer { lastTime = time }

      if gesture == nil {
         if hand.size >= widest.size { widest = hand }
         if hand.size <= narrowest.size { narrowest = hand }
         if widest.size > 0.1, hand.size < widest.size * 0.9, Self.isDeliberate(from: widest, to: hand) {
            gesture = .pinch
         } else if hand.size > 0.1, hand.size > narrowest.size * 1.1, Self.isDeliberate(from: narrowest, to: hand) {
            gesture = .spread
         }
         progress = 0
         speed = 0
      }
      guard let gesture else { return nil }

      let distance = gesture == .pinch
         ? (0.9 - hand.size / widest.size) / 0.4
         : (hand.size / max(narrowest.size, 0.001) - 1.1) / 0.5
      let newProgress = min(max(distance, 0), 1)
      let elapsed = time - lastTime
      if elapsed > 0.001 { speed = speed * 0.6 + (newProgress - progress) / elapsed * 0.4 }
      progress = newProgress
      return .changed(gesture, progress)
   }

   /// In a swipe the whole hand moves, but its size barely changes
   private static func isDeliberate(from start: Hand, to end: Hand) -> Bool {
      abs(end.size - start.size) > 0.4 * hypot(end.center.x - start.center.x, end.center.y - start.center.y)
   }

   private static func measure(_ points: [CGPoint]) -> Hand {
      // Positions go from 0 to 1 in both directions, but trackpads are wider than tall
      let points = points.map { CGPoint(x: $0.x * 1.6, y: $0.y) }
      let count = Double(points.count)
      let center = CGPoint(x: points.map(\.x).reduce(0, +) / count, y: points.map(\.y).reduce(0, +) / count)
      return Hand(size: points.map { hypot($0.x - center.x, $0.y - center.y) }.reduce(0, +) / count, center: center)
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
      // Nobody will report the end of a gesture that is still running
      if let event = Self.detector.withLock({ $0.update([], time: 0) }) { LauncherWindowController.shared.handle(event) }
   }

   private func forEachDevice(_ action: (UnsafeRawPointer) -> Void) {
      guard let devices else { return }
      for index in 0..<CFArrayGetCount(devices) {
         if let device = CFArrayGetValueAtIndex(devices, index) { action(device) }
      }
   }

   /// Layout of one touch: 96 bytes, state at 20 (4 = touching), normalized x and y at 32 and 36
   private nonisolated static let callback: Callback = { _, touches, count, time, _ in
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
      if let event = detector.withLock({ $0.update(positions, time: time) }) {
         DispatchQueue.main.async { LauncherWindowController.shared.handle(event) }
      }
      return 0
   }
}
