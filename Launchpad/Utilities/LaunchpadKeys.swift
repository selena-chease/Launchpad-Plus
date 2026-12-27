import Foundation

class LaunchpadKeys {
   private static let productKey = "Plus+"

   public static func isActivated(key: String) -> Bool {
      return key == productKey
   }
}
