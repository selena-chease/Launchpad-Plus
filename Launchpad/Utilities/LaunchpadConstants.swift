import SwiftUI

class LaunchpadConstants {
   
   // MARK: - Animation Constants
   static let springAnimation = Animation.interpolatingSpring(stiffness: 400, damping: 35)
   static let fadeAnimation = Animation.easeInOut(duration: 0.3)
   static let easeInOutAnimation = Animation.easeInOut(duration: 0.2)
   static let jiggleAnimation = Animation.easeInOut(duration: 0.2).repeatForever(autoreverses: true)
   static let dragDropAnimation = Animation.spring(response: 0.3, dampingFraction: 1.0)
   
   // MARK: - Layout Constants
   static let folderPreviewCount = 9 // Apps shown in folder preview (3x3 grid)
   static let iconDisplaySize: CGFloat = 256
   static let folderSizeMultiplier: CGFloat = 0.82
   static let categoryBoxSize: Int = 440
   
   // MARK: - Timing Constants
   static let hoverDelay: TimeInterval = 0.8
   /// How long an app that is no longer installed keeps its place in the layout
   static let absentAppLifetime: TimeInterval = 90 * 24 * 60 * 60
   
   // MARK: - Opacity Constants
   static let overlayOpacity: Double = 0.3
   static let dimmedOpacity: Double = 0.2
   
   // MARK: - UI Constants
   static let searchBarWidth: CGFloat = 300
   static let searchBarHeight: CGFloat = 36
   static let pageIndicatorActiveScale: CGFloat = 1.2
   static let dropZoneWidth: CGFloat = 60
   
   // MARK: - Scale Constants
   static let hoveredItemScale: CGFloat = 1.1
   static let folderCreationScale: CGFloat = 1.2
   
   // MARK: - Edit Mode Constants
   static let jiggleRotation: Double = 4.0  // degrees
   
   // MARK: - Mouse drag constants
   static let dragInitiationThreshold: CGFloat = 10  // Minimum movement to start drag
}
