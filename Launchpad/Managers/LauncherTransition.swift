import AppKit
import SwiftUI

/// A critically damped spring: reaches the target as fast as possible without swinging past it
struct Spring {
   var value: Double
   var target: Double
   var velocity = 0.0

   var isSettled: Bool { abs(value - target) < 0.002 && abs(velocity) < 0.05 }

   mutating func step(_ time: Double, stiffness: Double) {
      let distance = value - target
      let change = (velocity + stiffness * distance) * time
      let decay = exp(-stiffness * time)
      value = target + (distance + change) * decay
      velocity = (velocity - stiffness * change) * decay
      if value < 0 || value > 1 {
         value = min(max(value, 0), 1)
         velocity = 0
      }
   }
}

/// How far the launcher is open while a trackpad gesture moves it: 0 is closed, 1 is open.
/// Separate from `LauncherState` so that only the zoom is updated, not the pages.
@MainActor
final class LauncherTransition: NSObject, ObservableObject {
   static let shared = LauncherTransition()

   @Published private(set) var progress = 1.0

   private var spring = Spring(value: 1, target: 1)
   private var isFollowing = false
   private var completion: (() -> Void)?
   private var displayLink: CADisplayLink?
   private var lastFrame = 0.0

   private var window: NSWindow? { LauncherWindowController.shared.window }

   /// Icons come from slightly outside of the screen, in the direction the fingers move
   var scale: Double {
      NSWorkspace.shared.accessibilityDisplayShouldReduceMotion ? 1 : 1 + 0.22 * (1 - progress)
   }

   /// Stays right behind the fingers; the spring only evens out the steps between touch readings
   func follow(_ target: Double) {
      isFollowing = true
      completion = nil
      spring.target = target
      run()
   }

   /// Moves the rest of the way after the fingers are lifted, continuing at their speed
   func settle(to target: Double, completion: (() -> Void)? = nil) {
      isFollowing = false
      self.completion = completion
      spring.target = target
      run()
   }

   func jump(to value: Double) {
      displayLink?.invalidate()
      displayLink = nil
      completion = nil
      isFollowing = false
      spring = Spring(value: value, target: value)
      apply()
   }

   private func run() {
      guard displayLink == nil else { return }
      if spring.isSettled { return finish() }
      guard let link = (window?.screen ?? NSScreen.main)?.displayLink(target: self, selector: #selector(frame)) else {
         spring = Spring(value: spring.target, target: spring.target)
         return finish()
      }
      lastFrame = CACurrentMediaTime()
      link.add(to: .main, forMode: .common)
      displayLink = link
   }

   @objc private func frame(_ link: CADisplayLink) {
      let now = CACurrentMediaTime()
      spring.step(min(now - lastFrame, 0.05), stiffness: isFollowing ? 60 : 18)
      lastFrame = now
      if spring.isSettled { finish() } else { apply() }
   }

   private func finish() {
      displayLink?.invalidate()
      displayLink = nil
      spring = Spring(value: spring.target, target: spring.target)
      apply()
      let completion = completion
      self.completion = nil
      completion?()
   }

   private func apply() {
      if progress != spring.value { progress = spring.value }
      window?.alphaValue = spring.value
   }
}

/// Zooms the launcher's content, but not its background
struct TransitionZoom: ViewModifier {
   @ObservedObject private var transition = LauncherTransition.shared

   func body(content: Content) -> some View {
      content.scaleEffect(transition.scale)
   }
}
