import Foundation

struct WeatherLocation: Codable, Hashable, Sendable {
  let name: String
  let admin1: String?
  let country: String?
  let latitude: Double
  let longitude: Double

  var description: String {
    [name, admin1, country].compactMap { $0 }.joined(separator: ", ")
  }
  var valid: Bool {
    (-90...90).contains(latitude) && (-180...180).contains(longitude)
      && !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
      && description.count <= 220 && name.count <= 90
      && description.rangeOfCharacter(from: .controlCharacters) == nil
  }
  static func search(_ text: String, language: Language = .en) async throws -> [Self] {
    let query = text.trimmingCharacters(in: .whitespacesAndNewlines)
    guard (2...90).contains(query.count),
      var url = URLComponents(string: "https://geocoding-api.open-meteo.com/v1/search")
    else { throw Failure.invalid }
    url.queryItems = [
      .init(name: "name", value: query), .init(name: "count", value: "15"),
      .init(name: "language", value: language.rawValue), .init(name: "format", value: "json"),
    ]
    guard let address = url.string?.replacingOccurrences(of: "+", with: "%2B") else {
      throw Failure.invalid
    }
    struct Response: Decodable { let results: [WeatherLocation]? }
    let data = try await PublicData.download(address)
    return try JSONDecoder().decode(Response.self, from: data).results?.filter(\.valid) ?? []
  }
}
