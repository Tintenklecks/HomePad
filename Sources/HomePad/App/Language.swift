import Foundation

enum Language: String, CaseIterable, Codable {
  case en, de, fr, it

  var name: String {
    switch self {
    case .en: "English"
    case .de: "Deutsch"
    case .fr: "Français"
    case .it: "Italiano"
    }
  }

  // The existing German UI labels are lookup keys, shared with the ES5 client.
  static let catalog: [String: [String: String]] = {
    let path = "Web/translations.json"
    let url = Bundle.main.resourceURL?.appending(path: path)
    let packaged = url.flatMap { try? Data(contentsOf: $0) }
    let data =
      packaged
      ?? Bundle.module.resourceURL.flatMap { try? Data(contentsOf: $0.appending(path: path)) }
    guard let data else { return [:] }
    return (try? JSONDecoder().decode([String: [String: String]].self, from: data)) ?? [:]
  }()

  func text(_ key: String) -> String {
    if self == .de { return key }
    return Self.catalog[key]?[rawValue] ?? Self.catalog[key]?["en"] ?? key
  }
}

@MainActor @Observable final class LanguageSettings {
  static let shared = LanguageSettings()
  var current =
    Language(rawValue: UserDefaults.standard.string(forKey: "homepad.language") ?? "") ?? .en
  {
    didSet { UserDefaults.standard.set(current.rawValue, forKey: "homepad.language") }
  }
}

@MainActor func tr(_ key: String, _ arguments: String...) -> String {
  let template = LanguageSettings.shared.current.text(key)
  guard !arguments.isEmpty else { return template }
  return String(format: template, arguments: arguments)
}
