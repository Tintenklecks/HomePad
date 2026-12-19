import Foundation

// Mac-only settings, deliberately separate from the HTTP configuration.
struct Permissions: Codable, Sendable {
  var docker = true
  var calendar = true
  var reminders = true
  var codex = true
  var claude = true
  var gemini = true
  var mail = false
  var appleHome = false
  var assistant = false
  var server = ""
  // Optional so older permission files remain readable.
  var previews: Set<String>?

  func shares(_ source: String) -> Bool {
    previews?.contains(source) == true
  }

  func allows(_ id: String) -> Bool {
    switch id {
    case "docker": docker
    case "codex": codex
    case "claude": claude
    case "gemini": gemini
    case "mail": mail
    case "home": appleHome || assistant
    case "agenda": calendar || reminders
    default: true
    }
  }
}
