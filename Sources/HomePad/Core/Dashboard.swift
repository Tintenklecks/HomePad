import Foundation

struct Configuration: Encodable, Sendable {
  let config: Config
  let providers: [Provider]
  let places = PublicData.places.keys.sorted() + ["Aus"]
}

@MainActor @Observable final class Dashboard {
  private(set) var config = Config()
  private(set) var plugins: [Plugin] = []
  private(set) var rejected: [String] = []
  private(set) var approved: [String: String] = [:]
  var message = ""
  private(set) var permissions = Permissions()
  private let permissionFile: URL
  private let file: URL
  private let approvals: URL
  private let folder: URL
  private struct Cached {
    let date: ContinuousClock.Instant
    let card: Card
  }
  private var cache = [String: Cached]()
  private var pending = [String: ContinuousClock.Instant]()
  private var generation = 0
  var sources: [Provider] { Provider.builtins + plugins.filter { isEnabled($0) }.map(\.metadata) }
  var configuration: Configuration { Configuration(config: config, providers: sources) }

  init(root: URL = Paths.root) {
    permissionFile = root.appending(path: "permissions.json")
    if FileManager.default.fileExists(atPath: permissionFile.path) {
      do {
        permissions = try JSONDecoder().decode(
          Permissions.self, from: Data(contentsOf: permissionFile))
      } catch {
        permissions = Permissions(
          docker: false, calendar: false, reminders: false, codex: false, claude: false,
          gemini: false)
        message = tr("Zugriffe konnten nicht geladen werden. Bitte erneut freigeben.")
      }
    }
    file = root.appending(path: "settings.json")
    folder = root.appending(path: "Plugins")
    approvals = root.appending(path: "approved.json")
    approved =
      (try? JSONDecoder().decode([String: String].self, from: Data(contentsOf: approvals))) ?? [:]
    if FileManager.default.fileExists(atPath: file.path) {
      do { config = try JSONDecoder().decode(Config.self, from: Data(contentsOf: file)) } catch {
        message = tr("Konfiguration nicht lesbar. Standardwerte aktiv.")
      }
    }
    reload()
  }
  func isEnabled(_ plugin: Plugin) -> Bool { approved[plugin.id] == plugin.digest }
  func reload() {
    (plugins, rejected) = Plugin.scan(folder)
    config.reconcile(sources)
    if !config.valid(sources) {
      config = Config()
      config.reconcile(sources)
      message = tr("Ungültige Einstellungen. Standardwerte aktiv.")
    }
    invalidate()
  }
  func enable(_ plugin: Plugin, _ value: Bool) throws {
    guard try Plugin(directory: plugin.directory).digest == plugin.digest else {
      throw Failure.invalid
    }
    var next = approved
    next[plugin.id] = value ? plugin.digest : nil
    try JSONEncoder().encode(next).write(to: approvals, options: .atomic)
    approved = next
    reload()
    try save(config)
  }
  func save(_ next: Config) throws {
    guard next.valid(sources) else { throw Failure.invalid }
    try JSONEncoder().encode(next).write(to: file, options: .atomic)
    config = next
    invalidate()
  }
  func setPermissions(_ next: Permissions) throws {
    try JSONEncoder().encode(next).write(to: permissionFile, options: .atomic)
    permissions = next
    invalidate()
  }
  func invalidate() {
    generation += 1
    cache.removeAll()
    pending.removeAll()
  }
  // Cache invalidation on each access/layout change also revokes these lists.
  func lists(for id: String) -> [PanelList] {
    var result = permissions.allows(id) ? cache[id]?.card.lists ?? [] : []
    if id == "agenda", permissions.mail {
      result += cache["mail"]?.card.lists ?? []
    }
    return result
  }

  func articleURL(version: UUID, index: Int) -> String? {
    guard let feed = lists(for: "news").first, feed.version == version,
      feed.entries.indices.contains(index)
    else { return nil }
    return feed.entries[index].link
  }
  func snapshot(layout: [String: String] = [:]) -> Snapshot {
    let available = sources
    let widgets = Dictionary(
      uniqueKeysWithValues: available.filter { $0.id != "weather" }.map {
        ($0.id, $0.title)
      })
    // Only override known positions and registered widgets for this response.
    var visible = config
    for (page, slots) in config.slots {
      visible.slots[page] = slots.enumerated().map { index, original in
        guard let id = layout["\(page).\(index)"], widgets[id] != nil else { return original }
        return id
      }
    }
    var ids = Set(visible.slots.values.joined())
    let includeMail = ids.contains("agenda") && permissions.mail
    if includeMail { ids.insert("mail") }
    if config.place != "Aus" { ids.insert("weather") }
    var data = [String: Card]()
    let now = ContinuousClock.now
    for source in available where ids.contains(source.id) {
      let id = source.id
      guard permissions.allows(id) else {
        data[id] = Card(title: source.title, note: "Am Mac unter Zugriffe aktivieren.")
        continue
      }
      let last = cache[id]
      let expired =
        last.map { $0.date.duration(to: now) >= .seconds(config.intervals[id] ?? source.interval) }
        ?? true
      if pending[id] == nil && expired {
        pending[id] = now
        let plugin = plugins.first { $0.id == id }
        let version = generation
        let settings = config
        let access = permissions
        Task {
          let result: Card
          do {
            result = try await Readings.read(id, settings: settings, access: access, plugin: plugin)
          } catch {
            result = Card(note: "Quelle nicht erreichbar")
          }
          guard version == generation else { return }
          pending[id] = nil
          cache[id] = Cached(date: .now, card: result)
        }
      }
      var card = last?.card ?? Card(loading: true)
      if let start = pending[id], start.duration(to: now) > .seconds(15) {
        card = Card(note: "Keine Antwort · Zugriff prüfen")
      }
      card.title = source.title
      card.lists = card.lists?.map(\.preview)
      data[id] = card
    }
    if includeMail, let mail = data["mail"] {
      let unread = mail.rows?.first?.last ?? (mail.loading == true ? "Lädt …" : "Zugriff prüfen")
      if data["agenda"]?.rows == nil && data["agenda"]?.loading != true {
        data["agenda"] = Card(title: "Apple Mail", rows: [["Ungelesen", unread]])
      } else {
        data["agenda"]?.rows?.append(["Mail ungelesen", unread])
      }
      if let lists = mail.lists {
        let agenda = data["agenda"]?.lists ?? []
        data["agenda"]?.lists = agenda + lists
      }
    }
    visible.location = nil
    visible.intervals = [:]
    return Snapshot(
      config: visible, widgets: widgets, defaultSlots: layout.isEmpty ? nil : config.slots,
      data: data, waiting: data.values.contains { $0.loading == true })
  }
}
