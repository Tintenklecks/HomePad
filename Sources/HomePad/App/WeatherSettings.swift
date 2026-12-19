import SwiftUI

struct WeatherSettings: View {
  let dashboard: Dashboard
  @State private var query = ""
  @State private var results: [WeatherLocation] = []
  @State private var message = ""
  @State private var searching = false

  var body: some View {
    Section(tr("Wetterort")) {
      LabeledContent(
        tr("Aktuell"), value: dashboard.config.location?.description ?? tr(dashboard.config.place))
      HStack {
        TextField(tr("Ort oder Postleitzahl"), text: $query, prompt: Text(tr("z. B. Zofingen")))
          .onSubmit(search)
          .disabled(searching)
        Button(searching ? tr("Suche läuft …") : tr("Suchen"), action: search)
          .disabled(searching || query.count < 2)
        Button(tr("Wetter aus")) { select(nil) }.disabled(dashboard.config.place == "Aus")
      }
      if !message.isEmpty { Text(message) }
      ForEach(results, id: \.self) { item in
        Button(item.description) { select(item) }
      }
      Text(
        tr(
          "Die Suche sendet den Ortsnamen an Open-Meteo (GeoNames). Ein Klick auf einen Treffer speichert den Ort für alle Panels."
        )
      )
      .font(.callout).foregroundStyle(.secondary)
    }
  }

  private func search() {
    guard !searching else { return }
    searching = true
    results = []
    message = ""
    Task {
      defer { searching = false }
      do {
        results = try await WeatherLocation.search(query, language: LanguageSettings.shared.current)
        if results.isEmpty { message = tr("Kein Treffer. Prüfe den Ortsnamen.") }
      } catch { message = tr("Suche fehlgeschlagen. Bitte Ort und Verbindung prüfen.") }
    }
  }
  private func select(_ item: WeatherLocation?) {
    var next = dashboard.config
    next.location = item
    next.place = item?.name ?? "Aus"
    do {
      try dashboard.save(next)
      results = []
      message = ""
      query = ""
      dashboard.message = tr("Wettereinstellung gespeichert.")
    } catch { message = tr("Ort konnte nicht gespeichert werden.") }
  }
}
