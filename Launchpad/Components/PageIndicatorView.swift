import SwiftUI

struct PageIndicatorView: View {
   @Binding var currentPage: Int
   let pageCount: Int

   var body: some View {
      HStack(spacing: 0) {
         ForEach(0..<pageCount, id: \.self) { index in
            Group {
               if index == 0 {
                  Image(systemName: "tag.fill").font(.system(size: 9)).foregroundColor(.white)
               } else {
                  Circle().fill(Color.white).frame(width: 8, height: 8)
               }
            }
            .opacity(index == currentPage ? 1 : 0.4)
            .scaleEffect(index == currentPage ? LaunchpadConstants.pageIndicatorActiveScale : 1)
            // A larger target than the dot itself
            .frame(width: 24, height: 28)
            .contentShape(Rectangle())
            .onTapGesture {
               withAnimation(LaunchpadConstants.springAnimation) { currentPage = index }
            }
            .accessibilityLabel(index == 0 ? L10n.categories : "\(index)")
            .accessibilityAddTraits(.isButton)
         }
      }
      .animation(LaunchpadConstants.easeInOutAnimation, value: currentPage)
      .padding(.bottom, 12)
   }
}
