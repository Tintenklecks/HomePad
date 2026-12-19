import Foundation

enum Vault {
  static let original = Paths.home.appending(
    path: "Library/Mobile Documents/iCloud~md~obsidian/Documents/2ndBrain")
  static let bookmark = Paths.root.appending(path: "vault.bookmark")
  static func select(_ folder: URL) throws {
    let scoped = try? folder.bookmarkData(
      options: [.withSecurityScope, .securityScopeAllowOnlyReadAccess],
      includingResourceValuesForKeys: nil, relativeTo: nil)
    let data = try scoped ?? folder.bookmarkData(options: .minimalBookmark)
    try data.write(to: bookmark, options: .atomic)
  }
  static func read() -> Card {
    do {
      var stale = false
      // iCloud can block directory enumeration indefinitely before the user picks a vault.
      let data = try Data(contentsOf: bookmark)
      let scoped = try? URL(
        resolvingBookmarkData: data, options: [.withSecurityScope, .withoutUI],
        relativeTo: nil, bookmarkDataIsStale: &stale)
      let dir =
        try scoped
        ?? URL(
          resolvingBookmarkData: data, options: [.withoutUI],
          relativeTo: nil, bookmarkDataIsStale: &stale)
      let access = dir.startAccessingSecurityScopedResource()
      defer { if access { dir.stopAccessingSecurityScopedResource() } }
      if stale { try? select(dir) }
      return try counts(in: dir)
    } catch { return Card(note: "Bitte am Mac unter Zugriffe den Vault wählen.") }
  }
  static func counts(in dir: URL) throws -> Card {
    var total = 0
    var thoughts = 0
    var reminders = 0
    let fm = FileManager.default
    // Enumerate names only. Never open notes or follow directory symlinks.
    var dirs = [(dir, "")]
    while let (current, relative) = dirs.popLast() {
      let urls = try fm.contentsOfDirectory(
        at: current, includingPropertiesForKeys: [.isDirectoryKey, .isSymbolicLinkKey])
      for url in urls {
        let flags = try url.resourceValues(forKeys: [.isDirectoryKey, .isSymbolicLinkKey])
        if flags.isSymbolicLink == true { continue }
        if flags.isDirectory == true {
          dirs.append((url, relative + url.lastPathComponent + "/"))
          continue
        }
        guard url.pathExtension == "md" else { continue }
        total += 1
        if relative.hasPrefix("raw/ThoughtPeg/") { thoughts += 1 }
        if relative.hasPrefix("Reminder/") { reminders += 1 }
      }
    }
    return Card(rows: [
      ["Markdown-Dateien", String(total)], ["ThoughtPeg", String(thoughts)],
      ["Reminder-Dateien", String(reminders)],
    ])
  }
}
