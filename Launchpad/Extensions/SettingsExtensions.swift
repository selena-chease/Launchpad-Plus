import Foundation

extension LaunchpadSettings {
   var appsPerPage: Int {
      return columns * rows
   }

   var isActivated: Bool {
      return LaunchpadKeys.isActivated(key: productKey)
   }
}
