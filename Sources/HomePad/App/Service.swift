import AppKit
import EventKit
import ServiceManagement
import SystemConfiguration

@MainActor @Observable final class Service {
  let dashboard = Dashboard()
  let hostname =
    (SCDynamicStoreCopyLocalHostName(nil) as String? ?? "localhost").lowercased() + ".local"
  var localReady = false
  var lanReady = false
  var adminReady = false
  var error = ""
  var login = SMAppService.mainApp.status == .enabled
  var rememberedIP = UserDefaults.standard.string(forKey: "homepad.ip")
  var currentIP: String?
  private var started = false
  private var lanTask: Task<Void, Never>?
  private let calendar = EKEventStore()
  func chooseVault() {
    let panel = NSOpenPanel()
    panel.title = tr("Obsidian-Vault für HomePad")
    panel.message =
      tr("HomePad zählt nur Markdown-Dateien im ausgewählten Ordner und seinen Unterordnern.")
    panel.prompt = tr("Vault auswählen")
    panel.canChooseDirectories = true
    panel.canChooseFiles = false
    panel.allowsMultipleSelection = false
    panel.directoryURL = Vault.original.deletingLastPathComponent()
    guard panel.runModal() == .OK, let directory = panel.url else { return }
    do {
      try Vault.select(directory)
      dashboard.invalidate()
      dashboard.message = tr("Vault ausgewählt. Die Anzeige wird aktualisiert.")
    } catch { dashboard.message = tr("Ordnerfreigabe konnte nicht gespeichert werden.") }
  }
  private var monitor: Task<Void, Never>?
  var panelURL: String { "http://" + hostname + ":8787/" }
  var lanURL: String { "http://" + (currentIP ?? "") + ":8787/" }

  func start() {
    guard !started else { return }
    started = true
    do { try Paths.prepare() } catch { self.error = tr("HomePad-Ordner nicht verfügbar.") }
    if let arg = CommandLine.arguments.first(where: { $0.hasPrefix("--share=") }) {
      let ip = String(arg.dropFirst(8))
      if Access.isPrivate(ip) && Self.interfaceAddress() == ip { remember(ip) }
    }
    Task { await serve("127.0.0.1", admin: false) }
    Task { await serve("127.0.0.1", admin: true) }
    monitor = Task {
      while !Task.isCancelled {
        refreshNetwork()
        try? await Task.sleep(for: .seconds(8))
      }
    }
  }
  static func interfaceAddress() -> String? {
    var list: UnsafeMutablePointer<ifaddrs>?
    guard getifaddrs(&list) == 0 else { return nil }
    defer { freeifaddrs(list) }
    var item = list
    while let record = item?.pointee {
      defer { item = record.ifa_next }
      guard String(cString: record.ifa_name) == "en0", let addr = record.ifa_addr,
        Int32(addr.pointee.sa_family) == AF_INET,
        let mask = record.ifa_netmask
      else { continue }
      let netmask = mask.withMemoryRebound(to: sockaddr_in.self, capacity: 1) {
        $0.pointee.sin_addr.s_addr.bigEndian
      }
      guard netmask == 0xffff_ff00 else { continue }
      var ip = [CChar](repeating: 0, count: Int(INET_ADDRSTRLEN))
      guard
        getnameinfo(
          addr, socklen_t(addr.pointee.sa_len), &ip, socklen_t(ip.count), nil, 0, NI_NUMERICHOST)
          == 0
      else { continue }
      let value = String(
        decoding: ip.prefix(while: { $0 != 0 }).map { UInt8(bitPattern: $0) }, as: UTF8.self)
      if Access.isPrivate(value) { return value }
    }
    return nil
  }
  func remember(_ ip: String?) {
    UserDefaults.standard.set(ip, forKey: "homepad.ip")
    rememberedIP = ip
    refreshNetwork()
  }
  func refreshNetwork() {
    currentIP = Self.interfaceAddress()
    if currentIP != rememberedIP || currentIP == nil {
      lanTask?.cancel()
      lanTask = nil
      lanReady = false
    } else if let ip = currentIP, lanTask == nil {
      lanTask = Task { await serve(ip, admin: false) }
    }
  }
  private func serve(_ address: String, admin: Bool) async {
    let lan = address != "127.0.0.1"
    while !Task.isCancelled {
      do {
        guard let web = Paths.web else { throw Failure.invalid }
        let policy = Access(ip: lan ? address : rememberedIP, hostname: hostname)
        let app = try WebServer(dashboard: dashboard, access: policy, admin: admin, web: web)
        try await app.run(address: address) { [weak self] in
          await self?.ready(admin: admin, lan: lan)
        }
      } catch {
        if Task.isCancelled { return }
        if admin { adminReady = false } else if lan { lanReady = false } else { localReady = false }
        self.error =
          tr(
            "Port %@ auf %@ nicht verfügbar. Neuer Versuch in 10 Sekunden.",
            String(admin ? 8788 : 8787), address)
      }
      try? await Task.sleep(for: .seconds(10))
    }
  }
  private func ready(admin: Bool, lan: Bool) {
    if admin { adminReady = true } else if lan { lanReady = true } else { localReady = true }
    if adminReady && localReady && (lanReady || rememberedIP == nil) { error = "" }
  }
  func toggleLogin() {
    Task {
      do {
        if login {
          try await SMAppService.mainApp.unregister()
        } else {
          try SMAppService.mainApp.register()
        }
        login = SMAppService.mainApp.status == .enabled
        if SMAppService.mainApp.status == .requiresApproval {
          SMAppService.openSystemSettingsLoginItems()
        }
      } catch { self.error = tr("Anmeldeobjekt konnte nicht geändert werden.") }
    }
  }
  func request(_ type: EKEntityType) async {
    do {
      let granted: Bool
      if type == .event {
        granted = try await calendar.requestFullAccessToEvents()
      } else {
        granted = try await calendar.requestFullAccessToReminders()
      }
      dashboard.message =
        granted ? tr("Zugriff erteilt.") : tr("Bitte Zugriff in Datenschutz & Sicherheit prüfen.")
      dashboard.invalidate()
    } catch { dashboard.message = tr("Zugriff nicht verfügbar.") }
  }
  func copyURL() {
    NSPasteboard.general.clearContents()
    NSPasteboard.general.setString(lanURL, forType: .string)
  }
}
