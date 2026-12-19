import Foundation

enum Readings {
  static func read(_ id: String, settings: Config, access: Permissions, plugin: Plugin?)
    async throws -> Card
  {
    switch id {
    case "news": return try await PublicData.news()
    case "weather": return try await PublicData.weather(settings.place, location: settings.location)
    case "agenda": return await Agenda.read(access)
    case "home":
      var rows = [[String]]()
      if access.appleHome {
        let value = try? await background { try AppleServices.home() }
        rows.append(["Apple Home", value ?? "Kurzbefehl prüfen"])
      }
      if access.assistant {
        do { rows += try await HomeAssistant.read(access.server) } catch {
          rows.append(["Home Assistant", "Zugriff prüfen"])
        }
      }
      return Card(rows: rows)
    default:
      return try await background {
        if let plugin { return try plugin.read() }
        switch id {
        case "system": return try Machine.system()
        case "network": return try Machine.network()
        case "services": return try Machine.services()
        case "docker": return try Machine.docker()
        case "printing": return try Machine.printing()
        case "mail":
          return try AppleServices.inbox(preview: access.shares("mail"))
        case "claude", "gemini", "codex":
          var card = try id == "codex" ? Development.codex() : Activity.recent(id)
          if access.shares("topics") {
            let topics = Topics.recent(id)
            if !topics.isEmpty { card.lists = [PanelList("Letzte Themen", topics)] }
          }
          return card
        case "brain": return Vault.read()
        case "git": return try Development.git()
        case "build": return try Development.build()
        case "tests": return try Development.tests()
        default: throw Failure.invalid
        }
      }
    }
  }
}
