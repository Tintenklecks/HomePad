import Foundation

enum Development {
  static let derived = Paths.home.appending(path: "Library/Developer/Xcode/DerivedData")
  static func children(_ dir: URL) throws -> [URL] {
    try FileManager.default.contentsOfDirectory(
      at: dir, includingPropertiesForKeys: [.isDirectoryKey, .isSymbolicLinkKey],
      options: .skipsHiddenFiles)
  }
  static func folders(_ dir: URL) throws -> [URL] {
    try children(dir).filter {
      guard let info = try? $0.resourceValues(forKeys: [.isDirectoryKey, .isSymbolicLinkKey]) else {
        return false
      }
      return info.isDirectory == true && info.isSymbolicLink == false
    }
  }
  static func git() throws -> Card {
    var repos = [URL]()
    for folder in ["Projects", "Swift Projects"] {
      guard let first = try? folders(Paths.home.appending(path: folder)) else { continue }
      for dir in first {
        repos += ([dir] + ((try? folders(dir)) ?? [])).filter {
          FileManager.default.fileExists(atPath: $0.appending(path: ".git").path)
        }
      }
    }
    var dirty = 0
    var clean = 0
    for repo in repos {
      guard
        let status = try? Command.run(
          "/usr/bin/git",
          [
            "--no-optional-locks", "-c", "core.fsmonitor=false", "-C", repo.path, "status",
            "--porcelain", "--ignore-submodules=all",
          ])
      else { continue }
      if status.isEmpty { clean += 1 } else { dirty += 1 }
    }
    return Card(rows: [
      ["Repositories", String(repos.count)], ["Geändert", String(dirty)],
      ["Sauber", String(clean)], ["Ungeprüft", String(repos.count - dirty - clean)],
    ])
  }
  struct Manifest: Decodable {
    struct Entry: Decodable {
      struct Info: Decodable {
        let totalNumberOfErrors: Int?
        let totalNumberOfWarnings: Int?
      }
      let timeStoppedRecording: Double?
      let primaryObservable: Info?
    }
    let logs: [String: Entry]
  }
  static func build() throws -> Card {
    var newest = 0.0
    var result = Card(note: "Kein Build-Protokoll")
    for dir in try folders(derived) {
      let file = dir.appending(path: "Logs/Build/LogStoreManifest.plist")
      guard
        let manifest = try? PropertyListDecoder().decode(
          Manifest.self, from: Data(contentsOf: file))
      else { continue }
      for entry in manifest.logs.values {
        guard let time = entry.timeStoppedRecording, time > newest,
          let info = entry.primaryObservable,
          let errors = info.totalNumberOfErrors, let warnings = info.totalNumberOfWarnings
        else { continue }
        newest = time
        result = Card(rows: [
          ["Letzter Build", stamp(Date(timeIntervalSinceReferenceDate: time))],
          ["Fehler", String(errors)], ["Warnungen", String(warnings)],
        ])
      }
    }
    return result
  }
  static func tests() throws -> Card {
    let fm = FileManager.default
    var last: URL?
    var latest = Date.distantPast
    for dir in try folders(derived) {
      let bundles = (try? folders(dir.appending(path: "Logs/Test"))) ?? []
      for bundle in bundles where bundle.pathExtension == "xcresult" {
        if let date = try? bundle.appending(path: "Info.plist").resourceValues(forKeys: [
          .contentModificationDateKey
        ]).contentModificationDate, date > latest {
          latest = date
          last = bundle
        }
      }
    }
    guard let last else { return Card(note: "Keine Testpakete") }
    let keys: Set<URLResourceKey> = [.fileSizeKey, .isSymbolicLinkKey]
    guard let files = fm.enumerator(at: last, includingPropertiesForKeys: Array(keys)) else {
      throw Failure.unavailable
    }
    var bytes = 0
    for case let file as URL in files {
      let info = try file.resourceValues(forKeys: keys)
      if info.isSymbolicLink == true { throw Failure.invalid }
      bytes += info.fileSize ?? 0
      if bytes > 300_000_000 { return Card(note: "Testpaket über 300 MB") }
    }
    // xcresulttool may generate an index even on read.
    let copy = fm.temporaryDirectory.appending(path: UUID().uuidString + ".xcresult")
    defer { try? fm.removeItem(at: copy) }
    try fm.copyItem(at: last, to: copy)
    struct Summary: Decodable {
      let finishTime: Double
      let passedTests, failedTests, totalTestCount: Int
    }
    let raw = try Command.run(
      "/usr/bin/xcrun", ["xcresulttool", "get", "test-results", "summary", "--path", copy.path],
      seconds: 12)
    let test = try JSONDecoder().decode(Summary.self, from: raw)
    return Card(rows: [
      ["Testende", stamp(Date(timeIntervalSince1970: test.finishTime))],
      ["Bestanden", String(test.passedTests)], ["Fehlgeschlagen", String(test.failedTests)],
      ["Gesamt", String(test.totalTestCount)],
    ])
  }
  static func codex() throws -> Card {
    let root = Paths.home.appending(path: ".codex/sessions")
    guard FileManager.default.fileExists(atPath: root.path) else { throw Failure.unavailable }
    let format = DateFormatter()
    format.dateFormat = "yyyy/MM/dd"
    var count = 0
    var running = 0
    var unknown = 0
    for seconds in [0.0, -86400.0] {
      let dir = root.appending(path: format.string(from: Date.now.addingTimeInterval(seconds)))
      for file in (try? children(dir)) ?? [] where file.pathExtension == "jsonl" {
        guard
          let date = try? file.resourceValues(forKeys: [.contentModificationDateKey])
            .contentModificationDate,
          date.timeIntervalSinceNow > -900, let handle = try? FileHandle(forReadingFrom: file)
        else { continue }
        defer { try? handle.close() }
        count += 1
        let size = try handle.seekToEnd()
        try handle.seek(toOffset: size > 1_048_576 ? size - 1_048_576 : 0)
        let tail = try handle.read(upToCount: 1_048_576) ?? Data()
        let marks = ["task_started", "task_complete", "turn_aborted"].map { kind in
          tail.range(
            of: Data("\"type\":\"event_msg\",\"payload\":{\"type\":\"\(kind)\"".utf8),
            options: .backwards)?.lowerBound ?? -1
        }
        if marks.max() == (-1) { unknown += 1 } else if marks.max() == marks.first { running += 1 }
      }
    }
    return Card(rows: [
      ["Aktiv in 15 Min.", String(count)], ["Vermutlich laufend", String(running)],
      ["Unklar", String(unknown)],
    ])
  }
}
