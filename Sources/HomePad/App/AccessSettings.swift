import EventKit
import SwiftUI

struct AccessSettings: View {
  let service: Service
  private var board: Dashboard { service.dashboard }
  @State private var events = EKEventStore.authorizationStatus(for: .event)
  @State private var reminders = EKEventStore.authorizationStatus(for: .reminder)
  @State private var busy = false
  @State private var docker = ""
  @State private var mail = ""
  @State private var home = ""

  var body: some View {
    Form {
      Section {
        Text(
          tr(
            "Freigegebene Werte erscheinen im Heimnetz. Ausschalten stoppt den Abruf in HomePad. Systemrechte verwaltest du in Datenschutz & Sicherheit."
          )
        )
        .font(.callout)
      }
      Section(tr("Kalender & Aufgaben")) {
        eventRow(tr("Kalender"), .event, events, \.calendar)
        eventRow(tr("Erinnerungen"), .reminder, reminders, \.reminders)
        Text(tr("Für Termine und offene Aufgaben benötigt HomePad Vollzugriff."))
          .font(.callout)
      }
      Section("Apple Mail") {
        accessRow(tr("Ungelesene im Posteingang"), \.mail, mail) { testApple(mailbox: true) }
        Text(
          tr(
            "Öffnet Mail beim Einrichten. Bestätige die Automation für Mail. HomePad zählt ungelesene Mails im Posteingang."
          )
        )
        .font(.callout)
      }
      Section(tr("Vorschauen im Heimnetz")) {
        Text(
          tr(
            "Alle Geräte im freigegebenen Netz können diese Listen ohne Anmeldung über HTTP lesen. Die jeweilige Quelle muss ebenfalls aktiviert sein."
          )
        )
        .font(.callout)
        Toggle(tr("Termine und Erinnerungen mit Titel"), isOn: preview("agenda"))
        Toggle(tr("Betreff ungelesener Mails"), isOn: preview("mail"))
        Toggle(tr("Sitzungstitel der Coding-Assistenten"), isOn: preview("topics"))
      }
      Section("Apple Home") {
        accessRow(tr("Kurzbefehl „HomePad Status“"), \.appleHome, home) {
          testApple(mailbox: false)
        }
        Text(
          tr(
            "Erstelle in Kurzbefehle „HomePad Status“. Lies einen Gerätestatus aus und gib als Text eine Zahl, Temperatur oder Ein/Aus zurück. Nur einen eigenen, rein lesenden Kurzbefehl verwenden. Er läuft regelmässig für Smart Home."
          )
        )
        .font(.callout)
        if let url = URL(string: "shortcuts://") {
          Link(tr("Kurzbefehle öffnen"), destination: url)
        }
      }
      AssistantSettings(board: board)
      Section(tr("Entwicklung & System")) {
        Toggle("Codex", isOn: binding(\.codex))
        Toggle("Claude Code", isOn: binding(\.claude))
        Toggle("Antigravity / Gemini", isOn: binding(\.gemini))
        Text(
          tr(
            "Lokale Sitzungen mit Änderungen in den letzten 15 Minuten. Codex wertet zusätzlich Start- und Endmarken aus."
          )
        ).font(.callout)
        HStack {
          Toggle("Docker", isOn: binding(\.docker))
          Spacer()
          Text(docker).foregroundStyle(.secondary)
          Button(tr("Prüfen"), action: checkDocker).disabled(busy || !board.permissions.docker)
        }
        Text(
          tr(
            "Im Heimnetz sichtbar sind die Namen der laufenden Container sowie CPU- und RAM-Werte.")
        )
        .font(.callout)
      }
      Section("Second Brain") {
        Button(tr("Obsidian-Vault auswählen …"), systemImage: "folder") { service.chooseVault() }
        Text(tr("Nur Dateizahlen werden angezeigt. Der Mac merkt sich den ausgewählten Ordner."))
          .font(
            .callout)
      }
      Section(tr("Bilderrahmen")) {
        Text(
          tr(
            "Bei aktiviertem Freigabeordner werden dessen Bilder im Heimnetz sichtbar. Deine Fotos-Mediathek bleibt privat."
          )
        )
        Button(tr("Freigabeordner öffnen"), systemImage: "folder") {
          NSWorkspace.shared.open(Paths.gallery)
        }
      }
    }.formStyle(.grouped)
      .onAppear(perform: refresh)
      .onReceive(
        NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)
      ) { _ in refresh() }
  }
  private func refresh() {
    let current = EKEventStore.authorizationStatus(for: .event)
    let tasks = EKEventStore.authorizationStatus(for: .reminder)
    if current != events || tasks != reminders { board.invalidate() }
    events = current
    reminders = tasks
  }
  private func binding(_ key: WritableKeyPath<Permissions, Bool>) -> Binding<Bool> {
    Binding(
      get: { board.permissions[keyPath: key] },
      set: { value in
        var next = board.permissions
        next[keyPath: key] = value
        do {
          try board.setPermissions(next)
          board.message = value ? tr("Zugriff aktiviert.") : tr("Abruf ausgeschaltet.")
        } catch { board.message = tr("Freigabe konnte nicht gespeichert werden.") }
      })
  }
  private func preview(_ source: String) -> Binding<Bool> {
    Binding(
      get: { board.permissions.shares(source) },
      set: { value in
        var next = board.permissions
        var enabled = next.previews ?? []
        if value { enabled.insert(source) } else { enabled.remove(source) }
        next.previews = enabled
        do {
          try board.setPermissions(next)
          board.message = value ? tr("Vorschau aktiviert.") : tr("Vorschau ausgeschaltet.")
        } catch { board.message = tr("Freigabe konnte nicht gespeichert werden.") }
      })
  }
  private func eventRow(
    _ name: String, _ type: EKEntityType, _ status: EKAuthorizationStatus,
    _ key: WritableKeyPath<Permissions, Bool>
  ) -> some View {
    HStack {
      if status == .fullAccess {
        Toggle(name, isOn: binding(key))
        Spacer()
        Text(tr("Vollzugriff")).foregroundStyle(.secondary)
      } else {
        Text(name)
        Spacer()
        if status == .denied || status == .restricted {
          let anchor = type == .event ? "Calendars" : "Reminders"
          if let url = URL(
            string: "x-apple.systempreferences:com.apple.preference.security?Privacy_" + anchor)
          {
            Link(tr("Gesperrt · Einstellungen öffnen"), destination: url)
          }
        } else {
          Button(tr("Zugriff anfragen")) {
            Task {
              await service.request(type)
              refresh()
              if EKEventStore.authorizationStatus(for: type) == .fullAccess {
                binding(key).wrappedValue = true
              }
            }
          }
        }
      }
    }
  }
  private func accessRow(
    _ title: String, _ key: WritableKeyPath<Permissions, Bool>,
    _ info: String, action: @escaping () -> Void
  ) -> some View {
    VStack(alignment: .leading) {
      HStack {
        Text(title)
        Spacer()
        if board.permissions[keyPath: key] {
          Button(tr("Ausschalten")) {
            binding(key).wrappedValue = false
            if key == \.mail { mail = "" } else { home = "" }
          }
        }
        Button(
          board.permissions[keyPath: key] ? tr("Prüfen") : tr("Prüfen & aktivieren"), action: action
        )
      }.disabled(busy)
      if !info.isEmpty { Text(info).font(.callout).foregroundStyle(.secondary) }
    }
  }
  private func testApple(mailbox: Bool) {
    busy = true
    if mailbox { mail = tr("Prüfe Mail …") } else { home = tr("Starte Kurzbefehl …") }
    Task {
      defer { busy = false }
      do {
        let value = try await HomePad.background {
          try mailbox ? AppleServices.mail(allowLaunch: true) : AppleServices.home(test: true)
        }
        binding(mailbox ? \.mail : \.appleHome).wrappedValue = true
        if mailbox { mail = tr("%@ ungelesen", value) } else { home = "Apple Home · \(tr(value))" }
      } catch {
        if mailbox {
          mail = tr("Bitte Mail und Datenschutz & Sicherheit → Automation prüfen.")
        } else {
          home = tr("Bitte Namen, Home-Freigabe und Textausgabe des Kurzbefehls prüfen.")
        }
      }
    }
  }
  private func checkDocker() {
    busy = true
    Task {
      defer { busy = false }
      let card = try? await HomePad.background { try Machine.docker() }
      docker = card?.rows?.first?.last.map { tr("%@ aktiv", $0) } ?? tr("Docker Desktop prüfen")
      board.invalidate()
    }
  }
}
