import Foundation
import Security

enum HomeAssistant {
  enum Problem: Error { case address, token, denied, keychain, response }

  // Bind each credential to the validated origin. Never forward it to redirects.
  static func origin(_ text: String) throws -> String {
    guard var parts = URLComponents(string: text.trimmingCharacters(in: .whitespacesAndNewlines)),
      let scheme = parts.scheme?.lowercased(), let host = parts.host?.lowercased(),
      !host.isEmpty, parts.user == nil, parts.password == nil,
      parts.query == nil, parts.fragment == nil,
      ["", "/"].contains(parts.path), (1...65535).contains(parts.port ?? 80),
      host.wholeMatch(of: /[a-z0-9.-]+/) != nil,
      scheme == "https"
        || (scheme == "http"
          && (Access.isPrivate(host) || host.hasSuffix(".local")
            || ["127.0.0.1", "localhost"].contains(host)))
    else { throw Problem.address }
    parts.path = ""
    parts.host = host
    parts.scheme = scheme
    guard let result = parts.string else { throw Problem.address }
    return result
  }

  private static func key(_ server: String) -> [String: Any] {
    [
      kSecClass as String: kSecClassGenericPassword,
      kSecAttrService as String: "local.homepad.mac.homeassistant",
      kSecAttrAccount as String: server,
    ]
  }
  static func save(_ token: String, server: String) throws {
    let query = key(server)
    let attributes = [kSecValueData as String: Data(token.utf8)]
    let status = SecItemUpdate(query as CFDictionary, attributes as CFDictionary)
    if status == errSecItemNotFound {
      let item = query.merging(attributes) { _, new in new }
      guard SecItemAdd(item as CFDictionary, nil) == errSecSuccess else { throw Problem.keychain }
    } else if status != errSecSuccess {
      throw Problem.keychain
    }
  }
  static func forget(_ server: String) throws {
    let status = SecItemDelete(key(server) as CFDictionary)
    guard status == errSecSuccess || status == errSecItemNotFound else { throw Problem.keychain }
  }
  static func stored(_ server: String) throws -> String {
    var query = key(server)
    query[kSecReturnData as String] = true
    var value: CFTypeRef?
    guard SecItemCopyMatching(query as CFDictionary, &value) == errSecSuccess,
      let data = value as? Data, let token = String(data: data, encoding: .utf8)
    else { throw Problem.keychain }
    return token
  }
  static func read(_ server: String, token: String? = nil) async throws -> [[String]] {
    let address = try origin(server)
    guard let url = URL(string: address + "/api/states") else { throw Problem.address }
    let secret: String
    if let token { secret = token } else { secret = try await background { try stored(address) } }
    guard !secret.isEmpty, secret.utf8.allSatisfy({ (33...126).contains($0) }) else {
      throw Problem.token
    }
    var request = URLRequest(url: url, timeoutInterval: 8)
    request.setValue("Bearer " + secret, forHTTPHeaderField: "Authorization")
    let config = URLSessionConfiguration.ephemeral
    config.urlCache = nil
    config.httpShouldSetCookies = false
    config.urlCredentialStorage = nil
    config.timeoutIntervalForResource = 12
    let session = URLSession(configuration: config)
    defer { session.invalidateAndCancel() }
    let (bytes, response) = try await session.bytes(
      for: request, delegate: PublicData.RedirectBlocker())
    let status = (response as? HTTPURLResponse)?.statusCode
    if status == 401 || status == 403 { throw Problem.denied }
    let limit = 12_000_000
    guard status == 200, response.expectedContentLength <= limit else { throw Problem.response }
    var data = Data()
    for try await byte in bytes {
      guard data.count < limit else { throw Problem.response }
      data.append(byte)
    }
    return try rows(data)
  }
  static func rows(_ data: Data) throws -> [[String]] {
    struct State: Decodable { let entity_id, state: String }
    let states = try JSONDecoder().decode([State].self, from: data)
    func active(_ prefix: String) -> String {
      String(states.filter { $0.entity_id.hasPrefix(prefix) && $0.state == "on" }.count)
    }
    return [
      ["HA · Licht an", active("light.")], ["HA · Schalter an", active("switch.")],
      ["HA · Nicht verfügbar", String(states.filter { $0.state == "unavailable" }.count)],
    ]
  }
}
