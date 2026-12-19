import Foundation

struct DockerContainer: Codable, Sendable {
  let name: String
  var cpu: String?
  var memory: String?
  var limit: String?
  var memoryPercent: String?

  static let format = "{{.Name}}\t{{.CPUPerc}}\t{{.MemUsage}}\t{{.MemPerc}}"

  static func card(from output: String, namesOnly: Bool = false) throws -> Card {
    let containers = try output.split(whereSeparator: \.isNewline).map { line in
      if namesOnly { return DockerContainer(name: String(line)) }
      let fields = line.split(separator: "\t", omittingEmptySubsequences: false)
      guard fields.count == 4, !fields[0].isEmpty else { throw Failure.invalid }
      let memory = fields[2].components(separatedBy: " / ")
      return DockerContainer(
        name: String(fields[0]), cpu: String(fields[1]), memory: memory.first,
        limit: memory.count == 2 ? memory[1] : nil, memoryPercent: String(fields[3]))
    }.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    return Card(
      rows: [["Container aktiv", String(containers.count)]], containers: containers,
      note: namesOnly && !containers.isEmpty ? "Auslastung nicht verfügbar" : nil)
  }
}
