import Foundation

extension LaunchpadSettings {
   var appsPerPage: Int {
      return columns * rows
   }

   var isActivated: Bool {
      return LaunchpadKeys.isActivated(key: productKey)
   }

   /// The margin of the given display, or the common one when it has none of its own
   func margin(for display: String) -> Double {
      return displayMargins[display] ?? margin
   }

   /// Decodes saved settings. Settings added since they were saved keep their defaults,
   /// so an update never throws away the user's preferences or product key. The same goes for values it can't read.
   static func decode(from data: Data) throws -> LaunchpadSettings {
      let defaults = try JSONSerialization.jsonObject(with: JSONEncoder().encode(LaunchpadSettings())) as? [String: Any] ?? [:]
      let saved = try JSONSerialization.jsonObject(with: data) as? [String: Any] ?? [:]
      func decode(_ values: [String: Any]) throws -> LaunchpadSettings {
         let merged = try JSONSerialization.data(withJSONObject: defaults.merging(values) { $1 })
         return try JSONDecoder().decode(LaunchpadSettings.self, from: merged)
      }
      if let settings = try? decode(saved) { return settings.clamped() }
      return try decode(saved.filter { (try? decode([$0.key: $0.value])) != nil }).clamped()
   }

   /// Keeps every number in the range the settings window offers
   func clamped() -> LaunchpadSettings {
      func limit<T: Comparable>(_ value: T, _ range: ClosedRange<T>) -> T { min(max(value, range.lowerBound), range.upperBound) }
      var result = self
      result.columns = limit(columns, Self.columnRange)
      result.rows = limit(rows, Self.rowRange)
      result.folderColumns = limit(folderColumns, Self.folderColumnRange)
      result.folderRows = limit(folderRows, Self.folderRowRange)
      result.categoryColumns = limit(categoryColumns, Self.categoryRange)
      result.categoryRows = limit(categoryRows, Self.categoryRange)
      result.iconSize = limit(iconSize, 20...200)
      result.margin = limit(margin, 0...300)
      result.displayMargins = displayMargins.mapValues { limit($0, 0...300) }
      result.dropDelay = limit(dropDelay, 0...3)
      result.scrollDebounceInterval = limit(scrollDebounceInterval, 0...3)
      result.scrollActivationThreshold = limit(scrollActivationThreshold, 10...200)
      result.transparency = limit(transparency, 0...2)
      result.backgroundBlur = limit(backgroundBlur, 0...30)
      return result
   }
}
