import Foundation

enum AppleServices {
  static func inbox(preview: Bool) throws -> Card {
    if preview {
      // Fetch just two columns in bulk. Avoid a separate Apple event per message.
      let script = """
        const mail = Application("com.apple.mail");
        if (!mail.running()) throw Error("closed");
        const unread = mail.inbox.messages.whose({readStatus: false});
        const dates = unread.dateReceived();
        const subjects = unread.subject();
        if (dates.length !== subjects.length) throw Error("inbox changed");
        JSON.stringify(subjects.map((subject, i) => ({
          title: subject || "Ohne Betreff", time: dates[i].getTime()/1000
        })));
        """
      if let data = try? Command.run(
        "/usr/bin/osascript", ["-l", "JavaScript", "-e", script], seconds: 9),
        let result = try? mailCard(data)
      {
        return result
      }
    }
    return Card(
      rows: [["Ungelesen", try mail()]], note: preview ? "Vorschau nicht verfügbar" : nil)
  }

  static func mailCard(_ data: Data) throws -> Card {
    struct Message: Decodable {
      let title: String
      let time: Double
    }
    let unread = try JSONDecoder().decode([Message].self, from: data).sorted { $0.time > $1.time }
    let entries = unread.map {
      PanelList.Entry(title: $0.title, detail: stamp(Date(timeIntervalSince1970: $0.time)))
    }
    return Card(rows: [["Ungelesen", String(entries.count)]], lists: [PanelList("Mail", entries)])
  }

  static func mail(allowLaunch: Bool = false) throws -> String {
    let script = """
      if not \(allowLaunch ? "true" : "false") then
        if application id "com.apple.mail" is not running then return "closed"
      end if
      tell application id "com.apple.mail" to return unread count of inbox
      """
    let data = try Command.run(
      "/usr/bin/osascript", ["-e", script], seconds: allowLaunch ? 60 : 8, limit: 64)
    let text = String(decoding: data, as: UTF8.self).trimmingCharacters(in: .whitespacesAndNewlines)
    if text == "closed" { return "Mail öffnen" }
    guard let count = Int(text), count >= 0 else { throw Failure.invalid }
    return String(count)
  }

  static func home(test: Bool = false) throws -> String {
    let directory = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
    try FileManager.default.createDirectory(
      at: directory, withIntermediateDirectories: false,
      attributes: [.posixPermissions: 0o700])
    defer { try? FileManager.default.removeItem(at: directory) }
    let output = directory.appending(path: "result.txt")
    _ = try Command.run(
      "/usr/bin/shortcuts",
      [
        "run", "HomePad Status", "--output-type", "public.plain-text", "--output-path", output.path,
      ],
      seconds: test ? 60 : 12, limit: 4096)
    guard let size = try output.resourceValues(forKeys: [.fileSizeKey]).fileSize, size <= 256 else {
      throw Failure.invalid
    }
    return try value(String(contentsOf: output, encoding: .utf8))
  }
  static func value(_ text: String) throws -> String {
    let result = text.trimmingCharacters(in: .whitespacesAndNewlines)
    switch result.lowercased() {
    case "true", "ein", "an", "ja", "on": return "Ein"
    case "false", "aus", "nein", "off": return "Aus"
    default:
      guard result.wholeMatch(of: /-?[0-9]{1,6}([.,][0-9]{1,2})?( ?(°C|°F|%|W|kW))?/) != nil else {
        throw Failure.invalid
      }
      return result
    }
  }
}
