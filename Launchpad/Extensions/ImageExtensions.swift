import AppKit

extension NSImage {
   /// Draws the image into a single bitmap, so it won’t switch designs at small sizes and only uses the memory it needs.
   func flattenedForConsistency(targetPixelSize: CGFloat = LaunchpadConstants.iconDisplaySize) -> NSImage {
      let pixels = Int(targetPixelSize)
      guard pixels > 0, let context = CGContext(
         data: nil, width: pixels, height: pixels, bitsPerComponent: 8, bytesPerRow: 0,
         space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
      ) else { return self }

      context.interpolationQuality = .high
      let previous = NSGraphicsContext.current
      NSGraphicsContext.current = NSGraphicsContext(cgContext: context, flipped: false)
      draw(in: NSRect(x: 0, y: 0, width: pixels, height: pixels), from: .zero, operation: .copy, fraction: 1)
      NSGraphicsContext.current = previous

      guard let image = context.makeImage() else { return self }
      return NSImage(cgImage: image, size: NSSize(width: pixels, height: pixels))
   }

   /// Dominant hue (0–1); colorless icons sort after all colors
   var dominantHue: Double {
      let side = 16
      var data = [UInt8](repeating: 0, count: side * side * 4)
      let drawn = data.withUnsafeMutableBytes { buffer -> Bool in
         guard let context = CGContext(
            data: buffer.baseAddress, width: side, height: side, bitsPerComponent: 8, bytesPerRow: side * 4,
            space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
         ), let image = cgImage(forProposedRect: nil, context: nil, hints: nil) else { return false }
         context.draw(image, in: CGRect(x: 0, y: 0, width: side, height: side))
         return true
      }
      guard drawn else { return 2 }

      var bins = [Double](repeating: 0, count: 24)
      for i in stride(from: 0, to: data.count, by: 4) where data[i + 3] > 128 {
         let color = NSColor(srgbRed: Double(data[i]) / 255, green: Double(data[i + 1]) / 255, blue: Double(data[i + 2]) / 255, alpha: 1)
         bins[min(Int(color.hueComponent * 24), 23)] += color.saturationComponent * color.brightnessComponent
      }
      guard let best = bins.indices.max(by: { bins[$0] < bins[$1] }), bins[best] > 4 else { return 2 }
      return Double(best) / 24
   }
}
