import Foundation
import Testing

@testable import HomePad

struct PanelListTests {
  @Test func inbox() throws {
    let data = Data(
      #"[{"title":"Old","time":2},{"title":"New","time":4},{"title":"Middle","time":3}]"#.utf8)
    let mail = try AppleServices.mailCard(data)
    let list = try #require(mail.lists?.first)
    #expect(list.entries.map(\.title) == ["New", "Middle", "Old"])
    #expect(list.preview.entries.map(\.title) == ["New", "Middle"])
    #expect(list.preview.total == 3 && list.version == list.preview.version)
    #expect(try AppleServices.mailCard(Data("[]".utf8)).lists?.first?.entries.isEmpty == true)
  }

  @Test func listeners() {
    let ports = Machine.listeners(
      "p1\ncMac\nn127.0.0.1:8787\nn[::1]:8787\np2\ncWeb\nn*:80\nn*:8787\nn*:bad")
    #expect(ports.map(\.detail) == ["80", "8787"])
    #expect(ports.map(\.title) == ["Web", "Mac, Web"])
  }

  @Test func articles() throws {
    let items = (0..<12).map {
      "<item><title>News \($0)</title><link>https://www.srf.ch/news/\($0)</link></item>"
    }
    let feed = try PublicData.feed(
      Data(("<rss><channel>" + items.joined() + "</channel></rss>").utf8))
    #expect(feed.lists?.first?.entries.count == 12)
    #expect(feed.lists?.first?.entries.last?.link == "https://www.srf.ch/news/11")
    for invalid in [
      "http://www.srf.ch/test", "https://www.srf.ch@example.org/x", "https://www.srf.ch.evil.org/a",
      "https://www.srf.ch:3000/a", "file:///tmp/a",
    ] {
      #expect(PublicData.srfLink(invalid) == nil)
    }
    let html = """
      <html><head><title>Test</title></head><body><p class="article-lead">A &amp; B</p>
      <p>Menu</p><p class="article-paragraph">Read <b>this</b></p><script>ignored</script></body></html>
      """
    #expect(try PublicData.articleText(Data(html.utf8)) == ["A & B", "Read this"])
  }

  @Test func metadataOnly() throws {
    let fm = FileManager.default
    let root = fm.temporaryDirectory.appending(path: UUID().uuidString)
    defer { try? fm.removeItem(at: root) }
    let dir = root.appending(path: ".claude/projects/demo")
    try fm.createDirectory(at: dir, withIntermediateDirectories: true)
    let input = """
      {"type":"user","message":"private"}
      {"type":"ai-title","aiTitle":"Topic"}
      {"type":"last-prompt","lastPrompt":"private"}
      """
    try Data(input.utf8).write(to: dir.appending(path: "session.jsonl"))
    #expect(Topics.recent("claude", home: root).map(\.title) == ["Topic"])
    let codex = root.appending(path: ".codex")
    try fm.createDirectory(at: codex, withIntermediateDirectories: true)
    _ = try Command.run(
      "/usr/bin/sqlite3",
      [
        codex.appending(path: "state_5.sqlite").path,
        "CREATE TABLE threads(name TEXT, updated_at INTEGER, archived INTEGER, title TEXT); INSERT INTO threads VALUES ('Demo', 1, 0, 'private'), ('Hidden', 2, 1, 'private');",
      ])
    #expect(Topics.recent("codex", home: root).map(\.title) == ["Demo"])
    let gemini = root.appending(path: ".gemini/antigravity-cli")
    try fm.createDirectory(at: gemini, withIntermediateDirectories: true)
    _ = try Command.run(
      "/usr/bin/sqlite3",
      [
        gemini.appending(path: "conversation_summaries.db").path,
        "CREATE TABLE conversation_summaries(title TEXT,last_modified_time TEXT); INSERT INTO conversation_summaries VALUES ('Example','2026-12-18 09:00:00+00:00');",
      ])
    #expect(Topics.recent("gemini", home: root).map(\.title) == ["Example"])
  }

  @Test func legacyAccess() throws {
    let data = try JSONEncoder().encode(Permissions())
    var settings = try JSONDecoder().decode(Permissions.self, from: data)
    #expect(!settings.shares("topics") && !settings.shares("mail") && !settings.shares("agenda"))
    settings.previews = ["topics"]
    #expect(settings.shares("topics") && !settings.shares("mail"))
  }
}
