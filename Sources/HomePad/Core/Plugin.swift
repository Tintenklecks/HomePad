import CryptoKit
import Foundation

struct Plugin: Identifiable, Sendable {
  struct Manifest: Codable {
    let api: Int
    let id: String
    let title: String
    let interval: Int
  }
  struct Output: Codable {
    let rows: [[String]]?
    let note: String?
    func card() throws -> Card {
      let lines = rows ?? []
      guard lines.count <= 4,
        lines.allSatisfy({ $0.count == 2 && $0[0].count <= 20 && $0[1].count <= 18 }),
        (note?.count ?? 0) <= 96, !lines.isEmpty || !(note ?? "").isEmpty,
        lines.isEmpty || note == nil
      else { throw Failure.invalid }
      return Card(rows: rows, note: note)
    }
  }
  let metadata: Provider
  let directory: URL
  let digest: String
  var id: String { metadata.id }

  init(directory: URL) throws {
    self.directory = directory
    let manifest = directory.appending(path: "manifest.json")
    let executable = directory.appending(path: "widget")
    guard directory.pathExtension == "homepadplugin",
      try directory.resourceValues(forKeys: [.isSymbolicLinkKey]).isSymbolicLink != true,
      FileManager.default.isExecutableFile(atPath: executable.path)
    else { throw Failure.invalid }
    func read(_ path: URL, limit: Int) throws -> Data {
      let values = try path.resourceValues(forKeys: [
        .isRegularFileKey, .isSymbolicLinkKey, .fileSizeKey,
      ])
      guard values.isRegularFile == true, values.isSymbolicLink != true,
        (values.fileSize ?? Int.max) <= limit
      else { throw Failure.invalid }
      return try Data(contentsOf: path)
    }
    let json = try read(manifest, limit: 4096)
    let info = try JSONDecoder().decode(Manifest.self, from: json)
    guard info.api == 1, info.id.wholeMatch(of: /[a-z][a-z0-9-]{1,39}/) != nil,
      (1...20).contains(info.title.count), (30...86400).contains(info.interval),
      !Provider.builtins.contains(where: { $0.id == info.id }),
      !["constructor", "prototype"].contains(info.id)
    else { throw Failure.invalid }
    metadata = Provider(info.id, info.title, info.interval, 30)
    var hash = SHA256()
    hash.update(data: json)
    hash.update(data: try read(executable, limit: 32 * 1024 * 1024))
    digest = Data(hash.finalize()).base64EncodedString()
  }
  static func scan(_ folder: URL) -> ([Plugin], [String]) {
    let urls =
      (try? FileManager.default.contentsOfDirectory(
        at: folder, includingPropertiesForKeys: nil, options: .skipsHiddenFiles)) ?? []
    var found = [Plugin]()
    var rejected = [String]()
    for dir in urls.sorted(by: { $0.path < $1.path }) where dir.pathExtension == "homepadplugin" {
      if let plugin = try? Plugin(directory: dir), !found.contains(where: { $0.id == plugin.id }) {
        found.append(plugin)
      } else {
        rejected.append(dir.lastPathComponent)
      }
    }
    return (found, rejected)
  }
  func read() throws -> Card {
    guard try Plugin(directory: directory).digest == digest else {
      return Card(note: "Plugin geändert · erneut freigeben")
    }
    let data = try Command.run(
      directory.appending(path: "widget").path, seconds: 5, limit: 8192, plugin: true)
    return try JSONDecoder().decode(Output.self, from: data).card()
  }
}
