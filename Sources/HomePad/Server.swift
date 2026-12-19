import Foundation
import HTTPTypes
import Hummingbird

struct ClientContext: RequestContext {
  var coreContext: CoreRequestContextStorage
  let peer: String?
  init(source: Source) {
    coreContext = .init(source: source)
    peer = source.channel.remoteAddress?.ipAddress
  }
  var maxUploadSize: Int { 16384 }
}

struct Access: Sendable {
  let ip: String?
  let hostname: String
  static func parts(_ raw: String) -> [UInt8]? {
    let parts = raw.split(separator: ".", omittingEmptySubsequences: false)
    let bytes = parts.compactMap { UInt8($0) }
    guard parts.count == 4, bytes.count == 4, bytes.map(String.init).joined(separator: ".") == raw
    else { return nil }
    return bytes
  }
  static func isPrivate(_ ip: String) -> Bool {
    guard let a = parts(ip) else { return false }
    return a[0] == 10 || (a[0] == 172 && (16...31).contains(a[1])) || (a[0] == 192 && a[1] == 168)
  }
  func allows(_ peer: String, host: String, admin: Bool) -> Bool {
    let local = peer == "127.0.0.1"
    if admin { return local && ["127.0.0.1:8788", "localhost:8788"].contains(host) }
    if local && ["127.0.0.1:8787", "localhost:8787"].contains(host) { return true }
    guard let ip, Self.isPrivate(ip), let source = Self.parts(peer), let address = Self.parts(ip),
      host == ip + ":8787" || host == hostname + ":8787"
    else { return false }
    return local || source.prefix(3) == address.prefix(3)
  }
}

struct WebServer: HTTPResponder {
  let dashboard: Dashboard
  let access: Access
  let admin: Bool
  let pictures = Pictures()
  let token = UUID().uuidString + UUID().uuidString
  let assets: [String: Data]

  init(dashboard: Dashboard, access: Access, admin: Bool, web: URL) throws {
    self.dashboard = dashboard
    self.access = access
    self.admin = admin
    let filenames =
      admin
      ? ["admin.html", "admin.js", "static/i18n.js"]
      : [
        "panel.html", "static/icon.png", "static/icons.png", "static/day.jpg", "static/night.jpg",
        "static/panel.css", "static/i18n.js", "static/setup.js", "static/panel.js",
      ]
    var files = [String: Data]()
    for name in filenames {
      let url = web.appending(path: name)
      if name == "admin.html" {
        files["/"] = Data(
          try String(contentsOf: url, encoding: .utf8).replacingOccurrences(
            of: "ADMIN_TOKEN", with: token
          ).utf8)
      } else if name == "panel.html" {
        let buttons = zip(
          Config.views, ["Heute", "Entwicklung", "System", "Zuhause", "Bilder", "Uhr"]
        ).enumerated().map { n, pair in
          "<button id=\"v-\(pair.0)\"><span class=\"ico i\(n)\"></span><span>\(pair.1)</span></button>"
        }.joined()
        files["/"] = Data(
          try String(contentsOf: url, encoding: .utf8).replacingOccurrences(
            of: "NAV_BUTTONS", with: buttons
          ).utf8)
      } else {
        files["/" + name] = try Data(contentsOf: url)
      }
    }
    let translations = try Data(contentsOf: web.appending(path: "translations.json"))
    files["/translations.js"] = Data("var HomePadStrings = ".utf8) + translations + Data(";".utf8)
    assets = files
  }
  private func reply(
    _ status: HTTPResponse.Status, _ data: Data = Data(), _ type: String = "application/json"
  ) -> Response {
    var headers: HTTPFields = [
      .contentType: type, .cacheControl: "no-store", .xContentTypeOptions: "nosniff",
      .crossOriginResourcePolicy: "same-origin",
      .contentSecurityPolicy:
        "default-src 'self'; style-src 'self' 'unsafe-inline'; frame-ancestors 'none'; base-uri 'none'; form-action 'self'",
    ]
    if let key = HTTPField.Name("X-Frame-Options") { headers[key] = "DENY" }
    return Response(
      status: status, headers: headers, body: .init(byteBuffer: ByteBuffer(bytes: data)))
  }
  func respond(to request: Request, context: ClientContext) async throws -> Response {
    guard let peer = context.peer, let host = request.head.authority?.lowercased(),
      access.allows(peer, host: host, admin: admin)
    else { return reply(.forbidden) }
    let path = request.uri.path
    func header(_ name: String) -> String? { HTTPField.Name(name).flatMap { request.headers[$0] } }
    if let site = header("Sec-Fetch-Site"), ["cross-site", "same-site"].contains(site),
      !(path == "/" && request.method == .get && header("Sec-Fetch-Mode") == "navigate")
    {
      return reply(.forbidden)
    }
    if admin && ["/settings", "/places"].contains(path) && request.method == .post {
      guard request.headers[.origin] == "http://" + host, header("X-HomePad") == token,
        request.headers[.contentType]?.hasPrefix("application/json") == true
      else { return reply(.forbidden) }
      do {
        let body = try await request.body.collect(upTo: context.maxUploadSize)
        if path == "/places" {
          let name = try JSONDecoder().decode(String.self, from: Data(body.readableBytesView))
          let language = Language(rawValue: header("X-HomePad-Language") ?? "") ?? .en
          let results = try await WeatherLocation.search(name, language: language)
          return reply(.ok, try JSONEncoder().encode(results))
        }
        let config = try JSONDecoder().decode(Config.self, from: Data(body.readableBytesView))
        try await dashboard.save(config)
        return reply(.ok, Data("{\"saved\":true}".utf8))
      } catch { return reply(.badRequest) }
    }
    guard request.method == .get || request.method == .head else { return reply(.methodNotAllowed) }
    if let data = assets[path] {
      let ext = (path as NSString).pathExtension
      let type =
        [
          "js": "text/javascript; charset=utf-8", "css": "text/css", "png": "image/png",
          "jpg": "image/jpeg",
        ][ext] ?? "text/html; charset=utf-8"
      return reply(.ok, data, type)
    }
    if admin && path == "/configuration" {
      return reply(.ok, try JSONEncoder().encode(await dashboard.configuration))
    }
    if !admin && path == "/data" {
      var layout = [String: String]()
      if let raw = header("X-HomePad-Layout"), raw.utf8.count <= 2048 {
        layout = (try? JSONDecoder().decode([String: String].self, from: Data(raw.utf8))) ?? [:]
      }
      return reply(.ok, try JSONEncoder().encode(await dashboard.snapshot(layout: layout)))
    }
    if !admin && path.hasPrefix("/lists/") {
      let lists = await dashboard.lists(for: String(path.dropFirst(7)))
      guard !lists.isEmpty else { return reply(.notFound) }
      return reply(.ok, try JSONEncoder().encode(lists))
    }
    if !admin && path.hasPrefix("/article/") {
      let parts = path.split(separator: "/")
      guard parts.count == 3, let version = UUID(uuidString: String(parts[1])),
        let index = Int(parts[2]),
        let url = await dashboard.articleURL(version: version, index: index)
      else { return reply(.notFound) }
      guard let text = try? await PublicData.article(url) else { return reply(.badGateway) }
      return reply(.ok, try JSONEncoder().encode(text))
    }
    if !admin && path.hasPrefix("/picture/"), let number = Int(path.dropFirst(9)), number >= 0,
      let data = try? await pictures.image(index: number, personal: dashboard.config.photos)
    {
      return reply(.ok, data, "image/jpeg")
    }
    return reply(.notFound)
  }
  func run(address: String, ready: @escaping @Sendable () async -> Void) async throws {
    let app = Application(
      responder: self, configuration: .init(address: .hostname(address, port: admin ? 8788 : 8787)),
      onServerRunning: { _ in await ready() })
    try await app.run()
  }
}
