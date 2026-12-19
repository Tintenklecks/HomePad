import SwiftUI

struct AssistantSettings: View {
  let board: Dashboard
  @State private var address = ""
  @State private var token = ""
  @State private var status = ""
  @State private var busy = false
  @State private var allowHTTP = false

  private var saved: Bool { !board.permissions.server.isEmpty }
  private var insecure: Bool {
    address.lowercased().trimmingCharacters(in: .whitespacesAndNewlines).hasPrefix("http:")
  }

  var body: some View {
    Section("Home Assistant") {
      TextField(
        tr("Server"), text: $address,
        prompt: Text(tr("https://… oder http://homeassistant.local:8123"))
      )
      .disabled(saved).onChange(of: address) { allowHTTP = false }
      SecureField(
        tr("Langzeit-Token"), text: $token,
        prompt: Text(
          saved ? tr("Im Schlüsselbund gespeichert") : tr("Aus deinem Home-Assistant-Profil")))
      if insecure && !saved {
        Toggle(
          tr("HTTP im vertrauten Netz erlauben · Token wird unverschlüsselt gesendet"),
          isOn: $allowHTTP
        )
      }
      HStack {
        Button(
          board.permissions.assistant ? tr("Verbindung prüfen") : tr("Prüfen & aktivieren"),
          action: connect
        )
        .disabled(!saved && (address.isEmpty || token.isEmpty || (insecure && !allowHTTP)))
        if board.permissions.assistant {
          Button(tr("Ausschalten")) { disable(remove: false) }
        }
        if saved { Button(tr("Token entfernen"), role: .destructive) { disable(remove: true) } }
      }
      if !status.isEmpty { Text(status).font(.callout) }
      Text(
        tr(
          "Smart Home zeigt die Anzahl eingeschalteter Lichter, aktiver Schalter und nicht verfügbarer Entitäten. Der Token bleibt auf diesem Mac."
        )
      ).font(.callout)
    }.disabled(busy).onAppear { address = board.permissions.server }
  }

  private func connect() {
    busy = true
    status = tr("Prüfe Verbindung …")
    let input = token.trimmingCharacters(in: .whitespacesAndNewlines)
    token = ""
    Task {
      defer { busy = false }
      do {
        let server = try HomeAssistant.origin(address)
        guard !saved || server == board.permissions.server else {
          throw HomeAssistant.Problem.address
        }
        let rows = try await HomeAssistant.read(server, token: input.isEmpty ? nil : input)
        if !input.isEmpty {
          try await HomePad.background { try HomeAssistant.save(input, server: server) }
        }
        var next = board.permissions
        next.server = server
        next.assistant = true
        try board.setPermissions(next)
        address = server
        status = tr("Verbunden · %@ Lichter an", rows[0][1])
      } catch HomeAssistant.Problem.address {
        status = tr("Serveradresse ohne Pfad eingeben. HTTP nur im Heimnetz.")
      } catch HomeAssistant.Problem.keychain {
        status = tr("Schlüsselbund prüfen oder Token neu eingeben.")
      } catch HomeAssistant.Problem.denied, HomeAssistant.Problem.token {
        status = tr("Token abgelehnt. Bitte neu eingeben.")
      } catch {
        status = tr("Verbindung oder Speichern fehlgeschlagen. Serveradresse und Netzwerk prüfen.")
      }
    }
  }
  private func disable(remove: Bool) {
    busy = true
    token = ""
    Task {
      defer { busy = false }
      do {
        let server = board.permissions.server
        if remove { try await HomePad.background { try HomeAssistant.forget(server) } }
        var next = board.permissions
        next.assistant = false
        if remove {
          next.server = ""
          address = ""
          allowHTTP = false
        }
        try board.setPermissions(next)
        status = remove ? tr("Token auf dem Mac entfernt.") : tr("Abruf ausgeschaltet.")
      } catch { status = tr("Änderung fehlgeschlagen. Bitte Schlüsselbund prüfen.") }
    }
  }
}
