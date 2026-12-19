import Foundation

enum Topics {
  private struct Topic: Decodable {
    let title: String
    let time: Double
  }

  static func recent(_ id: String, home: URL = Paths.home) -> [PanelList.Entry] {
    var topics = [Topic]()
    switch id {
    case "codex":
      // The name is the short session label. The title column may contain a full prompt.
      topics = query(
        home.appending(path: ".codex/state_5.sqlite"),
        """
        SELECT name AS title, updated_at AS time FROM threads
        WHERE archived=0 AND trim(name)<>'' ORDER BY updated_at DESC LIMIT 20
        """)
    case "claude":
      topics = claude(home.appending(path: ".claude/projects"))
    case "gemini":
      for app in ["antigravity", "antigravity-ide", "antigravity-cli"] {
        topics += query(
          home.appending(path: ".gemini/\(app)/conversation_summaries.db"),
          """
          SELECT title, CAST(strftime('%s',last_modified_time) AS INTEGER) AS time
          FROM conversation_summaries WHERE trim(title)<>'' AND time>0
          ORDER BY time DESC LIMIT 20
          """)
      }
    default: break
    }
    var seen = Set<String>()
    return topics.sorted { $0.time > $1.time }.compactMap { item -> PanelList.Entry? in
      let name = item.title.trimmingCharacters(in: .whitespacesAndNewlines)
      guard !name.isEmpty, !name.contains("\n"), seen.insert(name).inserted else { return nil }
      return .init(
        title: String(name.prefix(120)), detail: stamp(Date(timeIntervalSince1970: item.time)))
    }.prefix(20).map { $0 }
  }

  private static func query(_ file: URL, _ sql: String) -> [Topic] {
    guard regular(file) != nil else { return [] }
    let wal = FileManager.default.fileExists(atPath: file.path + "-wal")
    let path = wal ? file.path : file.absoluteString + "?immutable=1"
    guard
      let data = try? Command.run(
        "/usr/bin/sqlite3",
        ["-init", "/dev/null", "-readonly", "-json", path, sql], seconds: 2)
    else { return [] }
    return (try? JSONDecoder().decode([Topic].self, from: data)) ?? []
  }

  private static func regular(_ file: URL) -> Date? {
    guard
      let info = try? file.resourceValues(forKeys: [
        .isRegularFileKey, .isSymbolicLinkKey, .contentModificationDateKey,
      ]),
      info.isRegularFile == true, info.isSymbolicLink != true
    else { return nil }
    return info.contentModificationDate
  }

  private static func claude(_ root: URL) -> [Topic] {
    var files = [(URL, Date)]()
    for dir in (try? Development.folders(root)) ?? [] {
      for file in (try? Development.children(dir)) ?? [] where file.pathExtension == "jsonl" {
        if let date = regular(file) { files.append((file, date)) }
      }
    }
    var results = [Topic]()
    for (file, date) in files.sorted(by: { $0.1 > $1.1 }).prefix(40) {
      guard let handle = try? FileHandle(forReadingFrom: file) else { continue }
      defer { try? handle.close() }
      guard let size = try? handle.seekToEnd() else { continue }
      let limit = 131072
      var label: String?
      for offset in size > limit ? [size - UInt64(limit), 0] : [0] {
        guard (try? handle.seek(toOffset: offset)) != nil,
          let bytes = try? handle.read(upToCount: limit)
        else { continue }
        for line in bytes.split(separator: 10).reversed() where line.count < 4096 {
          guard let row = try? JSONSerialization.jsonObject(with: Data(line)) as? [String: Any],
            let kind = row["type"] as? String, kind == "custom-title" || kind == "ai-title",
            let name = row[kind == "custom-title" ? "customTitle" : "aiTitle"] as? String
          else { continue }
          label = name
          break
        }
        if label != nil { break }
      }
      if let label { results.append(Topic(title: label, time: date.timeIntervalSince1970)) }
      if results.count == 20 { break }
    }
    return results
  }
}
