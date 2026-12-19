import Foundation

struct PanelList: Codable, Sendable {
  struct Entry: Codable, Sendable {
    let title: String
    var detail: String?
    var link: String?
  }

  let title: String
  var entries: [Entry]
  var subtitle: String?
  let total: Int
  let version: UUID

  init(_ title: String, _ entries: [Entry]) {
    self.title = title
    self.entries = entries
    total = entries.count
    version = UUID()
  }

  var preview: Self {
    var copy = self
    copy.entries = Array(entries.prefix(2))
    return copy
  }
}
