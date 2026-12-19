import EventKit
import SwiftUI

struct Preferences: View {
  let service: Service
  var body: some View {
    VStack(spacing: 4) {
      TabView {
        general.tabItem { Label("HomePad", systemImage: "house") }
        WidgetSettings(dashboard: service.dashboard).tabItem {
          Label(tr("Widgets"), systemImage: "rectangle.grid.2x2")
        }
        PluginSettings(dashboard: service.dashboard).tabItem {
          Label(tr("Plugins"), systemImage: "puzzlepiece.extension")
        }
        AccessSettings(service: service).tabItem {
          Label(tr("Zugriffe"), systemImage: "lock.shield")
        }
      }
      if !service.dashboard.message.isEmpty {
        Text(service.dashboard.message).font(.callout).padding(.bottom, 6)
      }
    }
  }
  var general: some View {
    Form {
      Section {
        @Bindable var language = LanguageSettings.shared
        Picker(tr("Sprache"), selection: $language.current) {
          ForEach(Language.allCases, id: \.self) { Text($0.name).tag($0) }
        }
        .onChange(of: language.current) { service.dashboard.message = "" }
      }
      WeatherSettings(dashboard: service.dashboard)
      Section(tr("Verbindung")) {
        LabeledContent(tr("Server"), value: service.localReady ? tr("Aktiv") : tr("Startet …"))
        if service.lanReady {
          LabeledContent(tr("Im Heimnetz"), value: service.panelURL)
          HStack {
            Text(service.lanURL).textSelection(.enabled)
            Spacer()
            Button(tr("Kopieren"), systemImage: "doc.on.doc") { service.copyURL() }
          }
        }
        if let ip = service.currentIP, ip != service.rememberedIP {
          Button(tr("Dashboard im privaten Netz auf %@ freigeben", ip)) { service.remember(ip) }
          Text(
            tr(
              "Alle Geräte im selben /24-Netz können die Anzeige und freigegebene Bilder über HTTP lesen."
            )
          ).font(.callout)
        }
        if service.rememberedIP != nil {
          Button(tr("Netzfreigabe ausschalten")) { service.remember(nil) }
        }
        if service.currentIP == nil {
          Text(tr("Keine private IPv4-Adresse mit Netzmaske /24 auf en0."))
        }
        if !service.error.isEmpty { Text(service.error).foregroundStyle(.red) }
      }
      Section {
        Toggle(
          tr("Bei der Anmeldung starten"),
          isOn: Binding(get: { service.login }, set: { _ in service.toggleLogin() }))
        if let url = URL(string: "http://127.0.0.1:8788/") {
          Link(tr("Alle Anzeigeoptionen und Intervalle im Browser bearbeiten"), destination: url)
        }
      }
    }.formStyle(.grouped)
  }
}

private struct WidgetSettings: View {
  let dashboard: Dashboard
  private var views: [String] { [tr("Heute"), tr("Entwicklung"), tr("System"), tr("Zuhause")] }
  var body: some View {
    Form {
      ForEach(0..<4, id: \.self) { index in
        let page = Config.views[index]
        Section(views[index]) {
          ForEach(Array((dashboard.config.slots[page] ?? []).indices), id: \.self) { slot in
            Picker(tr("Platz %@", String(slot + 1)), selection: selection(page, slot)) {
              ForEach(dashboard.sources.filter { $0.id != "weather" }) { p in
                Text(tr(p.title)).tag(p.id)
              }
            }
          }
        }
      }
    }.formStyle(.grouped)
  }
  func selection(_ page: String, _ slot: Int) -> Binding<String> {
    Binding(
      get: { dashboard.config.slots[page]?[slot] ?? "" },
      set: { id in
        var next = dashboard.config
        next.slots[page]?[slot] = id
        do {
          try dashboard.save(next)
          dashboard.message = tr("Widget gespeichert.")
        } catch { dashboard.message = tr("Speichern fehlgeschlagen.") }
      })
  }
}
