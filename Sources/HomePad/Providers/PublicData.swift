import Foundation

enum PublicData {
  static let places = [
    "Zürich": "47.38,8.54", "Bern": "46.95,7.45", "Basel": "47.56,7.59", "Luzern": "47.05,8.31",
    "Aarau": "47.39,8.05", "Genf": "46.20,6.14",
  ]
  final class RedirectBlocker: NSObject, URLSessionTaskDelegate {
    func urlSession(
      _ session: URLSession, task: URLSessionTask,
      willPerformHTTPRedirection response: HTTPURLResponse, newRequest request: URLRequest,
      completionHandler: @escaping @Sendable (URLRequest?) -> Void
    ) { completionHandler(nil) }
  }
  static func download(_ address: String, limit: Int = 512000) async throws -> Data {
    guard let url = URL(string: address) else { throw Failure.invalid }
    let (bytes, response) = try await URLSession.shared.bytes(
      for: URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 8),
      delegate: RedirectBlocker())
    guard (response as? HTTPURLResponse)?.statusCode == 200,
      response.expectedContentLength <= limit
    else { throw Failure.unavailable }
    var data = Data()
    for try await b in bytes {
      guard data.count < limit else { throw Failure.invalid }
      data.append(b)
    }
    return data
  }
  static func weather(_ place: String, location: WeatherLocation?) async throws -> Card {
    let coords: [String]
    if let location, location.valid, location.name == place {
      coords = [String(location.latitude), String(location.longitude)]
    } else if let pair = places[place]?.components(separatedBy: ","), pair.count == 2 {
      coords = pair
    } else {
      throw Failure.invalid
    }
    let url =
      "https://api.open-meteo.com/v1/forecast?latitude=\(coords[0])&longitude=\(coords[1])&"
      + Forecast.fields
    let bytes = try await download(url)
    return try JSONDecoder().decode(Forecast.self, from: bytes).card(place: place)
  }
  static func news() async throws -> Card {
    let data = try await download("https://www.srf.ch/news/bnf/rss/1646")
    return try feed(data)
  }
  static func feed(_ data: Data) throws -> Card {
    guard !String(decoding: data, as: UTF8.self).contains("<!DOCTYPE") else {
      throw Failure.invalid
    }
    let parser = XMLParser(data: data)
    let reader = RSSReader()
    parser.shouldResolveExternalEntities = false
    parser.delegate = reader
    guard parser.parse(), !reader.entries.isEmpty else { throw Failure.invalid }
    return Card(lists: [PanelList("SRF News", reader.entries)])
  }

  static func srfLink(_ link: String) -> String? {
    guard let url = URL(string: link), url.scheme == "https", url.host == "www.srf.ch",
      url.port == nil, url.user == nil, url.password == nil, !url.path.isEmpty
    else { return nil }
    return url.absoluteString
  }

  static func article(_ link: String) async throws -> [String] {
    guard let safe = srfLink(link) else { throw Failure.invalid }
    let html = try await download(safe, limit: 2_000_000)
    return try articleText(html)
  }

  static func articleText(_ data: Data) throws -> [String] {
    let doc = try XMLDocument(
      data: data, options: [.documentTidyHTML, .nodeLoadExternalEntitiesNever])
    let blocks = try doc.nodes(
      forXPath:
        "//p[@class='article-paragraph' or @class='article-lead'] | //h2[@class='article-heading']")
    let text = blocks.compactMap { $0.stringValue?.trimmingCharacters(in: .whitespacesAndNewlines) }
      .filter { !$0.isEmpty }
    guard !text.isEmpty else { throw Failure.unavailable }
    return text
  }
}

private final class RSSReader: NSObject, XMLParserDelegate {
  var entries = [PanelList.Entry]()
  private var inItem = false
  private var title = ""
  private var link = ""
  private var text: String?
  func parser(
    _ parser: XMLParser, didStartElement name: String, namespaceURI: String?,
    qualifiedName: String?, attributes: [String: String]
  ) {
    if name == "item" {
      inItem = true
      title = ""
      link = ""
    }
    if inItem && (name == "title" || name == "link") { text = "" }
  }
  func parser(_ parser: XMLParser, foundCharacters string: String) { text?.append(string) }
  func parser(_ parser: XMLParser, foundCDATA data: Data) {
    text?.append(String(decoding: data, as: UTF8.self))
  }
  func parser(
    _ parser: XMLParser, didEndElement name: String, namespaceURI: String?, qualifiedName: String?
  ) {
    guard inItem else { return }
    if let value = text?.trimmingCharacters(in: .whitespacesAndNewlines) {
      if name == "title" {
        title = value
        text = nil
      }
      if name == "link" {
        link = value
        text = nil
      }
    }
    if name == "item" {
      inItem = false
      if !title.isEmpty { entries.append(.init(title: title, link: PublicData.srfLink(link))) }
    }
  }
}
