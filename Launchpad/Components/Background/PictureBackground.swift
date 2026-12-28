import AppKit
import CoreImage
import ImageIO
import SwiftUI

/// Shows an image file, blurred once in the background instead of on every frame
struct PictureBackground: View {
   private struct Request: Equatable {
      let url: URL?
      let blur: Double
      let modified: Date?
   }

   let url: URL?
   let blur: Double

   @State private var image: CGImage?
   @State private var loaded: Request?

   var body: some View {
      ZStack {
         if let image {
            GeometryReader { geo in
               Image(decorative: image, scale: 1)
                  .resizable()
                  .aspectRatio(contentMode: .fill)
                  .frame(width: geo.size.width, height: geo.size.height)
                  .clipped()
            }
         } else {
            WindowBackground()
         }
      }
      .task(id: request) {
         let request = self.request
         guard request != loaded else { return }
         let result = await Self.render(url: request.url, blur: request.blur)
         guard !Task.isCancelled else { return }
         image = result
         loaded = request
      }
   }

   private var request: Request {
      let modified = url.flatMap { try? FileManager.default.attributesOfItem(atPath: $0.path)[.modificationDate] as? Date }
      return Request(url: url, blur: blur, modified: modified)
   }

   private nonisolated static func render(url: URL?, blur: Double) async -> CGImage? {
      guard let url, let source = CGImageSourceCreateWithURL(url as CFURL, nil) else { return nil }
      // A blurred picture needs far fewer pixels
      let size = blur > 2 ? 1280 : 4096
      let options: [CFString: Any] = [
         kCGImageSourceCreateThumbnailFromImageAlways: true,
         kCGImageSourceCreateThumbnailWithTransform: true,
         kCGImageSourceThumbnailMaxPixelSize: size
      ]
      guard let picture = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) else { return nil }
      guard blur > 0 else { return picture }

      let input = CIImage(cgImage: picture)
      let radius = blur * Double(picture.width) / 1600
      let output = input.clampedToExtent().applyingGaussianBlur(sigma: radius).cropped(to: input.extent)
      return CIContext(options: [.cacheIntermediates: false]).createCGImage(output, from: input.extent)
   }
}
