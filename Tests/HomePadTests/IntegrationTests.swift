import Foundation
import Testing

@testable import HomePad

struct IntegrationTests {
  @Test @MainActor func deviceLayout() throws {
    let root = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
    defer { try? FileManager.default.removeItem(at: root) }
    try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
    let board = Dashboard(root: root)
    var config = Config()
    config.place = "Aus"
    for (page, slots) in config.slots { config.slots[page] = slots.map { _ in "docker" } }
    try board.save(config)
    try board.setPermissions(Permissions(docker: false, claude: false))
    let custom = board.snapshot(layout: [
      "today.0": "claude", "today.1": "weather", "today.2": "removed-plugin",
      "dev.7": "mail", "invalid.1": "codex",
    ])
    #expect(custom.config.slots["today"] == ["claude", "docker", "docker"])
    #expect(custom.defaultSlots == config.slots)
    #expect(custom.widgets["claude"] == "Claude Code")
    #expect(custom.widgets["weather"] == nil)
    #expect(custom.data["claude"]?.note != nil)
    #expect(!custom.waiting)
    #expect(Set(custom.data.keys) == ["claude", "docker"])
    let other = board.snapshot()
    #expect(other.config.slots == config.slots && other.defaultSlots == nil)
    #expect(other.data["claude"] == nil)
    #expect(Dashboard(root: root).config == config)
  }
  @Test func existingLayout() throws {
    var config = Config()
    config.start = "frame"
    config.photos = true
    config.slots["dev"] = ["docker", "codex", "git", "build"]
    config.intervals["claude"] = nil
    config.reconcile(Provider.builtins)
    #expect(config.valid(Provider.builtins))
    #expect(config.slots["dev"] == ["docker", "codex", "claude", "gemini", "git", "build"])
    #expect(config.photos && config.start == "frame")
    let next = config
    config.reconcile(Provider.builtins)
    #expect(config == next)
  }

  @Test func weatherLocation() throws {
    var config = Config()
    config.place = "Zofingen"
    #expect(!config.validPlace)
    config.location = WeatherLocation(
      name: "Zofingen", admin1: "Aargau", country: "Schweiz", latitude: 47.28779, longitude: 7.94586
    )
    #expect(config.valid(Provider.builtins))
    #expect(try JSONDecoder().decode(Config.self, from: JSONEncoder().encode(config)) == config)
    config.place = "Bern"
    #expect(!config.validPlace)
    config.location = WeatherLocation(
      name: "Bern", admin1: nil, country: nil, latitude: -91, longitude: 0)
    #expect(!config.validPlace)
  }

  @Test func privateAccess() async throws {
    let fm = FileManager.default
    let root = fm.temporaryDirectory.appending(path: UUID().uuidString)
    try fm.createDirectory(at: root, withIntermediateDirectories: true)
    defer { try? fm.removeItem(at: root) }
    try await MainActor.run {
      let board = Dashboard(root: root)
      var config = Config()
      config.place = "Aus"
      for (key, slots) in config.slots { config.slots[key] = slots.map { _ in "docker" } }
      try board.save(config)
      var access = Permissions()
      access.docker = false
      access.server = "https://private.example"
      try board.setPermissions(access)
      let restored = Dashboard(root: root)
      #expect(!restored.permissions.docker)
      #expect(!restored.permissions.mail && !restored.permissions.allows("home"))
      let snapshot = restored.snapshot()
      #expect(!snapshot.waiting)
      #expect(snapshot.data["docker"]?.note != nil)
      #expect(snapshot.data["docker"]?.containers == nil)
      for data in [
        try JSONEncoder().encode(snapshot), try JSONEncoder().encode(restored.configuration),
      ] {
        #expect(!String(decoding: data, as: UTF8.self).contains("private.example"))
      }
    }
  }

  @Test func homeSummary() throws {
    let payload = Data(
      #"[{"entity_id":"light.private","state":"on"},{"entity_id":"light.room","state":"off"},{"entity_id":"sensor.secret","state":"unavailable"},{"entity_id":"switch.s","state":"on"}]"#
        .utf8)
    let rows = try HomeAssistant.rows(payload)
    #expect(rows.map { $0[1] } == ["1", "1", "1"])
    #expect(!rows.description.contains("private"))
    #expect(
      try HomeAssistant.origin("http://homeassistant.local:8123/")
        == "http://homeassistant.local:8123")
    #expect(try HomeAssistant.origin("https://HA.example") == "https://ha.example")
    for url in [
      "http://public.example", "https://example.org/other", "https://a:b@host", "ftp://127.0.0.1",
      "https://host?a=b", "http://127.0.0.1:99999",
    ] {
      #expect(throws: HomeAssistant.Problem.self) { try HomeAssistant.origin(url) }
    }
    #expect(try AppleServices.value("21,5 °C\n") == "21,5 °C")
    #expect(try AppleServices.value("true") == "Ein")
    #expect(throws: Failure.self) { try AppleServices.value("Private Namen") }
  }

  @Test func activity() throws {
    let fm = FileManager.default
    let root = fm.temporaryDirectory.appending(path: UUID().uuidString)
    defer { try? fm.removeItem(at: root) }
    for path in [
      ".claude/projects/example/test.jsonl", ".gemini/antigravity/conversations/test.pb",
      ".gemini/antigravity-ide/conversations/test.db-wal", ".gemini/tmp/example/chats/cli.json",
    ] {
      let file = root.appending(path: path)
      try fm.createDirectory(
        at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
      try Data("private transcript".utf8).write(to: file)
    }
    let now = Date.now.addingTimeInterval(1)
    #expect(Activity.recent("claude", home: root, now: now).rows?.first?.last == "1")
    let gemini = Activity.recent("gemini", home: root, now: now)
    #expect(gemini.rows?.first?.last == "2")
    #expect(
      Activity.recent("gemini", home: root, now: now.addingTimeInterval(901)).rows?.first?.last
        == "0")
    #expect(!String(decoding: try JSONEncoder().encode(gemini), as: UTF8.self).contains("private"))
  }
}
