import Foundation

enum Activity {
  // Count changed conversations, not running agents. Never open the transcripts.
  static func recent(_ id: String, home: URL = Paths.home, now: Date = .now) -> Card {
    var sessions = [String: Date]()
    var found = false
    func scan(_ dir: URL, extensions: Set<String>, prefix: String) {
      guard let files = try? Development.children(dir) else { return }
      found = true
      for file in files {
        guard extensions.contains(file.pathExtension),
          let info = try? file.resourceValues(forKeys: [
            .isRegularFileKey, .isSymbolicLinkKey, .contentModificationDateKey,
          ]),
          info.isRegularFile == true, info.isSymbolicLink != true,
          let date = info.contentModificationDate, date <= now
        else { continue }
        let key = prefix + file.deletingPathExtension().lastPathComponent
        sessions[key] = max(date, sessions[key] ?? .distantPast)
      }
    }
    if id == "claude" {
      if let folders = try? Development.folders(home.appending(path: ".claude/projects")) {
        found = true
        for folder in folders { scan(folder, extensions: ["jsonl"], prefix: "") }
      }
    } else {
      for product in ["antigravity", "antigravity-ide", "antigravity-cli"] {
        scan(
          home.appending(path: ".gemini/\(product)/conversations"),
          extensions: ["pb", "db", "db-wal"], prefix: "agy/")
      }
      for folder in (try? Development.folders(home.appending(path: ".gemini/tmp"))) ?? [] {
        scan(folder.appending(path: "chats"), extensions: ["json", "jsonl"], prefix: "cli/")
      }
    }
    guard found else { return Card(note: "Keine lokalen Sitzungsordner gefunden.") }
    let count = sessions.values.filter { now.timeIntervalSince($0) <= 900 }.count
    return Card(rows: [
      ["Aktiv in 15 Min.", String(count)],
      ["Zuletzt", sessions.values.max().map(stamp) ?? "–"],
    ])
  }
}
