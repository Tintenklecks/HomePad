import Foundation

enum Failure: Error { case invalid, unavailable, timedOut }

enum Paths {
  static let home = FileManager.default.homeDirectoryForCurrentUser
  static let root = home.appending(path: "Library/Application Support/HomePad")
  static let plugins = root.appending(path: "Plugins")
  static let gallery = root.appending(path: "Bilder")
  static let web = Bundle.main.resourceURL?.appending(path: "Web")
  static func prepare() throws {
    for dir in [root, plugins, gallery] {
      try FileManager.default.createDirectory(
        at: dir, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
    }
  }
}

struct Provider: Codable, Identifiable, Sendable {
  let id: String
  let title: String
  let interval: Int
  let minimum: Int
  init(_ id: String, _ title: String, _ interval: Int, _ minimum: Int) {
    self.id = id
    self.title = title
    self.interval = interval
    self.minimum = minimum
  }
  static let builtins: [Provider] = [
    .init("system", "Mac", 15, 10), .init("network", "Netzwerk", 30, 10),
    .init("services", "Dienste", 60, 30), .init("docker", "Docker", 60, 30),
    .init("git", "Git", 300, 120), .init("build", "Xcode", 120, 60),
    .init("tests", "Tests", 300, 120),
    .init("claude", "Claude Code", 30, 15), .init("gemini", "Antigravity / Gemini", 30, 15),
    .init("mail", "Apple Mail", 120, 60),
    .init("codex", "Codex", 30, 15), .init("brain", "Second Brain", 300, 120),
    .init("home", "Smart Home", 120, 60), .init("printing", "3D-Druck", 300, 60),
    .init("agenda", "Kalender & Aufgaben", 300, 60), .init("news", "SRF News", 900, 600),
    .init("weather", "Open-Meteo", 900, 600),
  ]
}

struct Config: Codable, Equatable, Sendable {
  static let layout = [
    "today": ["git", "system", "news"],
    "dev": ["codex", "claude", "gemini", "git", "build", "tests"],
    "mac": ["system", "network", "services", "docker"],
    "house": ["home", "printing", "brain", "agenda"],
  ]
  static let views = ["today", "dev", "mac", "house", "frame", "clock"]
  var slots = layout
  var intervals = Dictionary(uniqueKeysWithValues: Provider.builtins.map { ($0.id, $0.interval) })
  var theme = "light"
  var start = "today"
  var rotate = 0
  var slide = 45
  var photos = false
  var place = "Zürich"
  var location: WeatherLocation?

  var validPlace: Bool {
    if let location { return location.valid && place == location.name && place != "Aus" }
    return place == "Aus" || PublicData.places[place] != nil
  }

  func valid(_ sources: [Provider]) -> Bool {
    let ids = Set(sources.map(\.id))
    return ["light", "dark"].contains(theme) && Self.views.contains(start)
      && [0, 30, 60, 120, 300].contains(rotate) && (15...3600).contains(slide)
      && validPlace
      && Self.layout.keys == slots.keys && Set(intervals.keys) == ids
      && sources.allSatisfy { ($0.minimum...86400).contains(intervals[$0.id] ?? 0) }
      && slots.allSatisfy { page, items in
        items.count == Self.layout[page]?.count
          && items.allSatisfy { $0 != "weather" && ids.contains($0) }
      }
  }

  mutating func reconcile(_ sources: [Provider]) {
    let ids = Set(sources.map(\.id))
    intervals = Dictionary(
      uniqueKeysWithValues: sources.map {
        ($0.id, max($0.minimum, intervals[$0.id] ?? $0.interval))
      })
    if var dev = slots["dev"], dev.count == 4 {
      dev.insert(contentsOf: ["claude", "gemini"], at: (dev.firstIndex(of: "codex") ?? 3) + 1)
      slots["dev"] = dev
    }
    for (page, items) in slots {
      guard let defaults = Self.layout[page], items.count == defaults.count else { continue }
      slots[page] = items.enumerated().map { ids.contains($1) ? $1 : defaults[$0] }
    }
  }
}

struct Card: Codable, Sendable {
  var title: String = ""
  var rows: [[String]]?
  var containers: [DockerContainer]?
  var meters: [[String]]?
  var note: String?
  var lists: [PanelList]?
  var loading: Bool?
  var place: String?
  var temp: Int?
  var label: String?
  var code: Int?
}

struct Snapshot: Encodable, Sendable {
  let time = Int64(Date.now.timeIntervalSince1970 * 1000)
  let offset = TimeZone.current.secondsFromGMT()
  let config: Config
  let widgets: [String: String]
  let defaultSlots: [String: [String]]?
  let data: [String: Card]
  let waiting: Bool
}

func stamp(_ date: Date) -> String {
  let formatter = DateFormatter()
  formatter.dateFormat = "dd.MM. · HH:mm"
  return formatter.string(from: date)
}
