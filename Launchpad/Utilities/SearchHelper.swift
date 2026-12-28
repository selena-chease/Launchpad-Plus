import Foundation

/// Ranked app search: names, initials, romanized names (e.g. Pinyin) and the English file name, ignoring case and accents
@MainActor
enum SearchHelper {
   private struct Key {
      let names: [String]
      let initials: [String]
   }

   private static var keys: [String: Key] = [:]

   static func search(_ query: String, in apps: [AppInfo]) -> [AppInfo] {
      let term = normalize(query)
      guard !term.isEmpty else { return [] }
      return apps.enumerated()
         .compactMap { offset, app in score(term, app).map { (score: $0, offset: offset, app: app) } }
         .sorted { ($0.score, -$0.app.openCount, $0.offset) < ($1.score, -$1.app.openCount, $1.offset) }
         .map(\.app)
   }

   static func matches(_ query: String, name: String) -> Bool {
      let term = normalize(query)
      return !term.isEmpty && normalize(name).contains(term)
   }

   private static func score(_ term: String, _ app: AppInfo) -> Int? {
      let key = key(for: app)
      if key.names.contains(where: { $0.hasPrefix(term) }) { return 0 }
      if key.names.contains(where: { $0.contains(" " + term) }) { return 1 }
      if key.initials.contains(where: { $0.hasPrefix(term) }) { return 2 }
      let compact = term.replacingOccurrences(of: " ", with: "")
      if key.names.contains(where: { $0.contains(term) || $0.replacingOccurrences(of: " ", with: "").contains(compact) }) { return 3 }
      return nil
   }

   private static func key(for app: AppInfo) -> Key {
      let id = app.path + "\n" + app.name
      if let key = keys[id] { return key }
      let fileName = URL(fileURLWithPath: app.path).deletingPathExtension().lastPathComponent
      let names = Array(Set([app.name, fileName].map(normalize)))
      let key = Key(names: names, initials: names.map { $0.split(whereSeparator: { !$0.isLetter && !$0.isNumber }).compactMap(\.first).map(String.init).joined() })
      keys[id] = key
      return key
   }

   private static func normalize(_ text: String) -> String {
      let latin = text.applyingTransform(.toLatin, reverse: false) ?? text
      return latin.folding(options: [.caseInsensitive, .diacriticInsensitive, .widthInsensitive], locale: nil)
         .trimmingCharacters(in: .whitespacesAndNewlines)
   }
}
