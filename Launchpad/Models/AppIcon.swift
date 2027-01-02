import AppKit

/// The app icon choices. Automatic is the icon the app comes with, which follows light and dark mode; the others are drawn here.
enum AppIcon: String, Codable, CaseIterable, AppIconChoice {
   case automatic, light, dark, midnight, sunset, emerald, grid, rocket

   var title: String {
      switch self {
      case .automatic: return L10n.automatic
      case .light: return L10n.iconLight
      case .dark: return L10n.iconDark
      case .midnight: return L10n.iconMidnight
      case .sunset: return L10n.iconSunset
      case .emerald: return L10n.iconEmerald
      case .grid: return L10n.grid
      case .rocket: return L10n.iconRocket
      }
   }

   func image(px: Int) -> NSImage? {
      self == .automatic ? NSImage(named: "AppIcon") : AppIconArt.image(px: px, draw)
   }

   @MainActor func apply() {
      AppIconArt.install(rawValue, self == .automatic ? nil : { draw() }, defaults: .standard)
   }

   private struct Palette {
      let top, bottom, bar, glass: NSColor
      let tiles: [NSColor]

      init(_ top: Int, _ bottom: Int, bar: NSColor, glass: Int = 0xFFFFFF, tiles: [Int]) {
         self.top = AppIconArt.color(top)
         self.bottom = AppIconArt.color(bottom)
         self.bar = bar
         self.glass = AppIconArt.color(glass)
         self.tiles = tiles.map { AppIconArt.color($0) }
      }
   }

   private static let colorful = [0xFF9230, 0xFF55AC, 0x00CFA0, 0xC587FF, 0x50B3FF, 0x9A9A9F]

   private var palette: Palette {
      let clear = AppIconArt.color(0xFFFFFF, 0.24)
      switch self {
      case .automatic, .light:
         return Palette(0xFFFFFF, 0xE9E9EC, bar: AppIconArt.color(0xA6A6AB), tiles: Self.colorful)
      case .dark:
         return Palette(0x38383B, 0x121214, bar: AppIconArt.color(0x69696D), tiles: Self.colorful)
      case .midnight:
         return Palette(0x2C3454, 0x0B0E1C, bar: clear, tiles: [0x4FE3F0, 0x59B4FF, 0x7C8CFF, 0x59B4FF, 0x7C8CFF, 0xB07CFF])
      case .sunset:
         return Palette(0xFFB340, 0xE8336B, bar: AppIconArt.color(0xFFFFFF, 0.34), tiles: [0xFFF3DC, 0xFFE0B0, 0xFFF3DC, 0xFFD0C2, 0xFFF3DC, 0xFFC2D2])
      case .emerald:
         return Palette(0x2FD39B, 0x07645C, bar: clear, tiles: [0xFFFFFF, 0xD4FBE8, 0xFFFFFF, 0xD4FBE8, 0xFFFFFF, 0xFFD45C])
      case .grid:
         return Palette(0x46B8FF, 0x1366F0, bar: clear, tiles: [0xFFFFFF])
      case .rocket:
         return Palette(0x8F7BFF, 0x3C25B5, bar: clear, tiles: [0xFFFFFF, 0xFF7A59, 0xFFC93C])
      }
   }

   private func draw() {
      let colors = palette
      AppIconArt.background(colors.top, colors.bottom)
      switch self {
      case .grid: drawGrid(colors)
      case .rocket: drawRocket(colors)
      default: drawLauncher(colors)
      }
   }

   /// The search field above six apps, as on the automatic icon.
   private func drawLauncher(_ colors: Palette) {
      fill(NSRect(x: 230, y: 617, width: 564, height: 150), 75, colors.bar)
      colors.glass.set()
      let lens = NSBezierPath(ovalIn: NSRect(x: 276, y: 662, width: 68, height: 68))
      lens.lineWidth = 13
      lens.stroke()
      line(NSPoint(x: 335, y: 671), NSPoint(x: 353, y: 653), 14)
      for (index, color) in colors.tiles.enumerated() {
         tile(NSRect(x: 256 + index % 3 * 192, y: 432 - index / 3 * 177, width: 128, height: 128), 34, color)
      }
   }

   /// Nine apps and nothing else.
   private func drawGrid(_ colors: Palette) {
      for index in 0..<9 {
         tile(NSRect(x: 250 + index % 3 * 194, y: 250 + index / 3 * 194, width: 136, height: 136), 38, colors.tiles[0])
      }
   }

   private func drawRocket(_ colors: Palette) {
      NSGraphicsContext.saveGraphicsState()
      defer { NSGraphicsContext.restoreGraphicsState() }
      let turn = NSAffineTransform()
      turn.translateX(by: 512, yBy: 512)
      turn.rotate(byDegrees: -45)
      turn.concat()

      // The flame, the fins and the body, pointing up
      colors.tiles[2].setFill()
      shape(NSPoint(x: -58, y: -170)) { $0.curve(to: NSPoint(x: 0, y: -350), controlPoint1: NSPoint(x: -70, y: -250), controlPoint2: NSPoint(x: -20, y: -290))
         $0.curve(to: NSPoint(x: 58, y: -170), controlPoint1: NSPoint(x: 20, y: -290), controlPoint2: NSPoint(x: 70, y: -250)) }
      colors.tiles[1].setFill()
      for side: CGFloat in [-1, 1] {
         shape(NSPoint(x: side * 90, y: 40)) { $0.curve(to: NSPoint(x: side * 210, y: -210), controlPoint1: NSPoint(x: side * 190, y: 0), controlPoint2: NSPoint(x: side * 220, y: -90))
            $0.line(to: NSPoint(x: side * 80, y: -140)) }
      }
      AppIconArt.shadow(0.25, y: -8, blur: 22) {
         colors.tiles[0].setFill()
         shape(NSPoint(x: -80, y: -170)) { $0.curve(to: NSPoint(x: 0, y: 340), controlPoint1: NSPoint(x: -170, y: 60), controlPoint2: NSPoint(x: -110, y: 250))
            $0.curve(to: NSPoint(x: 80, y: -170), controlPoint1: NSPoint(x: 110, y: 250), controlPoint2: NSPoint(x: 170, y: 60)) }
      }
      colors.bottom.setFill()
      NSBezierPath(ovalIn: NSRect(x: -52, y: 58, width: 104, height: 104)).fill()
   }

   private func shape(_ start: NSPoint, _ add: (NSBezierPath) -> Void) {
      let path = NSBezierPath()
      path.move(to: start)
      add(path)
      path.close()
      path.fill()
   }

   private func tile(_ rect: NSRect, _ radius: CGFloat, _ color: NSColor) {
      AppIconArt.shadow(0.22, y: -8, blur: 18) { fill(rect, radius, color) }
      let top = color.blended(withFraction: 0.18, of: .white) ?? color, bottom = color.blended(withFraction: 0.06, of: .black) ?? color
      NSGradient(colors: [top, bottom])?.draw(in: NSBezierPath(roundedRect: rect, xRadius: radius, yRadius: radius), angle: -90)
   }

   private func fill(_ rect: NSRect, _ radius: CGFloat, _ color: NSColor) {
      color.setFill()
      NSBezierPath(roundedRect: rect, xRadius: radius, yRadius: radius).fill()
   }

   private func line(_ start: NSPoint, _ end: NSPoint, _ width: CGFloat) {
      let path = NSBezierPath()
      path.move(to: start)
      path.line(to: end)
      path.lineWidth = width
      path.lineCapStyle = .round
      path.stroke()
   }
}
