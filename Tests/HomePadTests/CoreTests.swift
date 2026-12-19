import Foundation
import Testing

@testable import HomePad

struct AccessTests {
  let access = Access(ip: "192.168.1.10", hostname: "dashboard.local")
  @Test(arguments: [
    "0.0.0.0", "127.0.0.1", "192.168.1.300", "192.168.1", "100.64.1.1", "172.32.0.1", "8.8.8.8",
    "192.168.01.2",
  ])
  func blockedAddresses(_ input: String) { #expect(!Access.isPrivate(input)) }
  @Test func localPanel() {
    #expect(access.allows("192.168.1.42", host: "dashboard.local:8787", admin: false))
    #expect(access.allows("192.168.1.42", host: "192.168.1.10:8787", admin: false))
    #expect(!access.allows("192.168.2.42", host: "dashboard.local:8787", admin: false))
    #expect(!access.allows("192.168.1.42", host: "remote.local:8787", admin: false))
    #expect(!access.allows("192.168.1.42", host: "127.0.0.1:8787", admin: false))
    #expect(!access.allows("192.168.1.42", host: "127.0.0.1:8788", admin: true))
    #expect(access.allows("127.0.0.1", host: "127.0.0.1:8788", admin: true))
  }
}

struct DataTests {
  @Test func dockerStats() throws {
    let card = try DockerContainer.card(
      from: """
        web-10\t0.01%\t75.82MiB / 7.748GiB\t0.96%
        web-2\t164.30%\t1.5GiB / 2GiB\t75.00%
        """)
    #expect(card.rows == [["Container aktiv", "2"]])
    let items = try #require(card.containers)
    #expect(items.map(\.name) == ["web-2", "web-10"])
    #expect(items.first?.cpu == "164.30%")
    #expect(items.first?.memory == "1.5GiB")
    #expect(items.first?.limit == "2GiB")
    #expect(items.first?.memoryPercent == "75.00%")
    #expect(try DockerContainer.card(from: "").rows == [["Container aktiv", "0"]])
    #expect(throws: Failure.self) { try DockerContainer.card(from: "incomplete") }
    let fallback = try DockerContainer.card(from: "worker\n", namesOnly: true)
    #expect(fallback.containers?.first?.name == "worker")
    #expect(fallback.containers?.first?.cpu == nil)
    #expect(fallback.note != nil)
  }
  @Test func configValidation() {
    var c = Config()
    #expect(c.valid(Provider.builtins))
    c.intervals["git"] = 1
    #expect(!c.valid(Provider.builtins))
    c = Config()
    c.slots["today"] = ["other", "git", "brain"]
    #expect(!c.valid(Provider.builtins))
    c.reconcile(Provider.builtins)
    #expect(c.slots["today"] == ["git", "git", "brain"])
    c.place = "https://example.org"
    #expect(!c.valid(Provider.builtins))
  }
  @Test func rss() throws {
    let xml = Data(
      "<rss><channel><title>Ignore</title><item><title>A &amp; B</title></item><item><title><![CDATA[News]]></title></item></channel></rss>"
        .utf8)
    #expect(try PublicData.feed(xml).lists?.first?.entries.map(\.title) == ["A & B", "News"])
    #expect(throws: Failure.self) { try PublicData.feed(Data("<!DOCTYPE rss><rss/>".utf8)) }
  }
  @Test func processBounds() throws {
    #expect(try Command.text("/bin/echo", ["OK"]) == "OK\n")
    #expect(throws: Failure.self) { try Command.run("/bin/echo", ["abc"], limit: 2) }
    #expect(throws: Failure.self) { try Command.run("/bin/sleep", ["2"], seconds: 0.1) }
  }
  @Test func invalidOutput() {
    #expect(throws: Failure.self) { try Plugin.Output(rows: [["one"]], note: nil).card() }
    #expect(throws: Failure.self) {
      try Plugin.Output(rows: nil, note: String(repeating: "a", count: 97)).card()
    }
    #expect(throws: Failure.self) {
      try Plugin.Output(rows: [["one", "two"]], note: "extra").card()
    }
  }
  @Test @MainActor func lifecycle() async throws {
    let fm = FileManager.default
    let root = fm.temporaryDirectory.appending(path: UUID().uuidString)
    defer { try? fm.removeItem(at: root) }
    let folder = root.appending(path: "Plugins/Week.homepadplugin")
    try fm.createDirectory(at: folder, withIntermediateDirectories: true)
    let manifest = folder.appending(path: "manifest.json")
    let executable = folder.appending(path: "widget")
    let json = Data(#"{"api":1,"id":"week","interval":60,"title":"Woche"}"#.utf8)
    try json.write(to: manifest)
    let src = URL(filePath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
      .deletingLastPathComponent().appending(path: "Examples/Week/Week.swift")
    _ = try Command.run("/usr/bin/swiftc", [src.path, "-o", executable.path], seconds: 45)
    let board = Dashboard(root: root)
    let source = try #require(board.plugins.first)
    #expect(!board.isEnabled(source))
    #expect(!board.sources.contains { $0.id == "week" })
    try board.enable(source, true)
    var config = board.config
    config.place = "Aus"
    for (page, items) in config.slots { config.slots[page] = items.map { _ in "week" } }
    try board.save(config)
    #expect(board.snapshot().waiting)
    for _ in 0..<100 {
      if !board.snapshot().waiting { break }
      try await Task.sleep(for: .milliseconds(30))
    }
    #expect(board.snapshot().data["week"]?.rows?.first?.first == "Kalenderwoche")
    #expect(Dashboard(root: root).config == config)
    try (json + Data(" ".utf8)).write(to: manifest)
    #expect(try source.read().note != nil)
    board.reload()
    #expect(!board.sources.contains { $0.id == "week" })
    #expect(board.config.slots == Config.layout)
    try fm.removeItem(at: executable)
    try fm.createSymbolicLink(at: executable, withDestinationURL: URL(filePath: "/bin/echo"))
    board.reload()
    #expect(board.plugins.isEmpty)
    #expect(board.rejected.count == 1)
  }
}

struct VaultTests {
  @Test func countsOnlyFilesInVault() throws {
    let fm = FileManager.default
    let root = fm.temporaryDirectory.appending(path: UUID().uuidString)
    defer { try? fm.removeItem(at: root) }
    let raw = root.appending(path: "raw/ThoughtPeg")
    try fm.createDirectory(at: raw, withIntermediateDirectories: true)
    try Data("private".utf8).write(to: raw.appending(path: "note.md"))
    try Data().write(to: root.appending(path: "skip.txt"))
    try fm.createSymbolicLink(at: root.appending(path: "alias"), withDestinationURL: raw)
    let result = try Vault.counts(in: root)
    #expect(result.rows?.map { $0[1] } == ["1", "1", "0"])
    #expect(!String(decoding: try JSONEncoder().encode(result), as: UTF8.self).contains("private"))
  }
}
